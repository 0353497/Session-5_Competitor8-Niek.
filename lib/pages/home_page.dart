import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vier_tore_gym/pages/login_page.dart';
import 'package:vier_tore_gym/services/api_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  DateTime selectedDate = DateTime(2025, 6);
  int? selectedCourseID;
  Map<String, dynamic>? selectedCourseDetails;
  Future<List> courses = ApiService.getCourses();
  bool isLoadingCourseDetails = false;
  String? currentUsername;

  @override
  void initState() {
    super.initState();
    _loadUsername();
  }

  Future<void> _loadUsername() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      currentUsername = prefs.getString("Username");
    });
  }

  DateTime get weekStart {
    final now = selectedDate;
    final monday = now.subtract(Duration(days: now.weekday - 1));
    return DateTime(monday.year, monday.month, monday.day);
  }

  bool get canGoPreviousWeek {
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final previousWeekStart = weekStart.subtract(Duration(days: 7));
    return previousWeekStart.isAfter(todayStart) ||
        previousWeekStart.isAtSameMomentAs(todayStart);
  }

  String getCourseStatus(Map<String, dynamic> course) {
    if (currentUsername == null) return "notBooked";
    bool isBooked = false;
    final bookings = course["bookings"] as List?;
    if (bookings != null) {
      for (var booking in bookings) {
        isBooked = booking["username"] == currentUsername;
      }
    }

    if ((bookings?.length ?? 0) > course["maxParticipants"] && isBooked) {
      return "waitingList";
    }
    if (isBooked) return "Booked";
    return "notBooked";
  }

  bool isCourseInPast(String startTime) {
    final courseTime = DateTime.parse(startTime);
    return courseTime.isBefore(DateTime.now());
  }

  Color getCourseColor(Map<String, dynamic> course) {
    final isPast = isCourseInPast(course["start"]);
    final status = getCourseStatus(course);

    if (isPast) {
      if (status == "booked") {
        return Colors.green.withOpacity(0.3);
      }
      return Colors.grey.withOpacity(0.3);
    } else {
      if (status == "booked") return Colors.green;
      if (status == "waitingList") return Colors.yellow;
      return Colors.grey;
    }
  }

  double getCourseOpacity(Map<String, dynamic> course) {
    return isCourseInPast(course["start"]) ? 0.5 : 1.0;
  }

  Future<void> selectCourse(int courseId) async {
    setState(() {
      selectedCourseID = courseId;
      isLoadingCourseDetails = true;
    });

    try {
      final details = await ApiService.getCourse(courseId);
      setState(() {
        selectedCourseDetails = details;
        isLoadingCourseDetails = false;
      });
    } catch (e) {
      setState(() {
        isLoadingCourseDetails = false;
      });
    }
  }

  Future<void> handleBooking() async {
    if (selectedCourseID == null) return;

    try {
      await ApiService.bookCourse(selectedCourseID!);
      await refreshData();
    } catch (e) {
      print("Error booking course: $e");
    }
  }

  Future<void> handleJoinWaitingList() async {
    if (selectedCourseID == null) return;

    try {
      await ApiService.joinWaitingList(selectedCourseID!);
      await refreshData();
    } catch (e) {
      print("Error joining waiting list: $e");
    }
  }

  Future<void> handleRemoveBooking() async {
    if (selectedCourseID == null) return;

    try {
      await ApiService.removeBooking(selectedCourseID!);
      await refreshData();
    } catch (e) {
      print("Error removing booking: $e");
    }
  }

  Future<void> refreshData() async {
    setState(() {
      courses = ApiService.getCourses();
    });
    if (selectedCourseID != null) {
      await selectCourse(selectedCourseID!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPortrait =
        MediaQuery.of(context).orientation == Orientation.portrait;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text("VierToreGym Courses"),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await ApiService.signOut();
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => LoginPage()),
                );
              }
            },
            icon: Icon(Icons.logout, color: Colors.white),
            label: Text("Sign Out", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: SafeArea(
        child: isPortrait ? buildPortraitLayout() : buildLandscapeLayout(),
      ),
    );
  }

  Widget buildPortraitLayout() {
    return Column(
      children: [
        weekSelector(),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                calendarView(),
                if (selectedCourseDetails != null)
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: courseDetailsView(),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget buildLandscapeLayout() {
    return Column(
      children: [
        weekSelector(),
        Expanded(
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: SingleChildScrollView(child: calendarView()),
              ),
              if (selectedCourseDetails != null)
                Expanded(
                  flex: 1,
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: courseDetailsView(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget calendarView() {
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        if (details.primaryVelocity! > 0) {
          if (canGoPreviousWeek) {
            setState(() {
              selectedDate = selectedDate.subtract(Duration(days: 7));
            });
          }
        } else if (details.primaryVelocity! < 0) {
          setState(() {
            selectedDate = selectedDate.add(Duration(days: 7));
          });
        }
      },
      child: FutureBuilder(
        future: courses,
        builder: (context, asyncSnapshot) {
          if (asyncSnapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }
          if (!asyncSnapshot.hasData) {
            return Center(child: Text("No courses available"));
          }

          final allCourses = asyncSnapshot.data!;
          return Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < 7; i++)
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final DateTime shownDate = weekStart.add(
                          Duration(days: i),
                        );

                        final coursesToShow = allCourses.where((course) {
                          final DateTime courseTime = DateTime.parse(
                            course["start"],
                          );
                          return courseTime.year == shownDate.year &&
                              courseTime.month == shownDate.month &&
                              courseTime.day == shownDate.day;
                        }).toList();

                        coursesToShow.sort((a, b) {
                          final aTime = DateTime.parse(a["start"]);
                          final bTime = DateTime.parse(b["start"]);
                          return aTime.compareTo(bTime);
                        });

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                          child: Column(
                            children: [
                              Text(
                                DateFormat("EEE").format(shownDate),
                                textAlign: TextAlign.center,
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                DateFormat("d MMM").format(shownDate),
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12),
                              ),
                              SizedBox(height: 8),
                              ...coursesToShow.map((course) {
                                final courseDuration = Duration(
                                  minutes: course["duration"],
                                );
                                final DateTime start = DateTime.parse(
                                  course["start"],
                                );
                                final DateTime end = start.add(courseDuration);
                                final isSelected =
                                    selectedCourseID == course["id"];

                                return GestureDetector(
                                  onTap: () => selectCourse(course["id"]),
                                  child: Container(
                                    margin: EdgeInsets.only(bottom: 8),
                                    padding: EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: getCourseColor(course),
                                      border: isSelected
                                          ? Border.all(
                                              color: Colors.blue,
                                              width: 2,
                                            )
                                          : null,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Opacity(
                                      opacity: getCourseOpacity(course),
                                      child: Column(
                                        children: [
                                          Text(
                                            course["title"].toString(),
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          SizedBox(height: 4),
                                          Text(
                                            "${DateFormat("HH:mm").format(start)}-${DateFormat("HH:mm").format(end)}",
                                            style: TextStyle(fontSize: 10),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget courseDetailsView() {
    if (isLoadingCourseDetails) {
      return Center(child: CircularProgressIndicator());
    }

    final course = selectedCourseDetails!;
    final status = getCourseStatus(course);
    final isPast = isCourseInPast(course["start"]);
    final isFullyBooked =
        course["bookings"]?.length >= course["maxParticipants"];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              course["title"].toString(),
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            if (course["thumbnail"] != null)
              Image.network(
                "${ApiService.baseUrl}${course["thumbnail"]}",
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 200,
                    color: Colors.grey[300],
                    child: Icon(Icons.image_not_supported),
                  );
                },
              ),
            SizedBox(height: 16),
            Text(
              course["description"]?.toString() ?? "No description available",
              style: TextStyle(fontSize: 14),
            ),
            SizedBox(height: 16),
            Text(
              "Maximum participants: ${course["maxParticipants"]}",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              "Status: ${_getStatusText(status)}",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: _getStatusColor(status),
              ),
            ),
            if (status == "waitingList" &&
                course["waitingListPosition"] != null)
              Text(
                "Position in waiting list: ${course["waitingListPosition"]}",
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            SizedBox(height: 16),
            if (!isPast) ...[
              if (status == "notBooked" && !isFullyBooked)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: handleBooking,
                    child: Text("Book Course"),
                  ),
                ),
              if (status == "notBooked" && isFullyBooked)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: handleJoinWaitingList,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                    ),
                    child: Text("Join Waiting List"),
                  ),
                ),
              if (status == "booked" || status == "waitingList")
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: handleRemoveBooking,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                    child: Text("Remove Booking"),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  String _getStatusText(String status) {
    switch (status) {
      case "booked":
        return "Booked";
      case "waitingList":
        return "On Waiting List";
      case "notBooked":
        return "Not Booked";
      default:
        return "Unknown";
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case "booked":
        return Colors.green;
      case "waitingList":
        return Colors.orange;
      case "notBooked":
        return Colors.grey;
      default:
        return Colors.black;
    }
  }

  Widget weekSelector() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              DateFormat.yMMMd().format(weekStart),
              style: TextStyle(fontSize: 16),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: canGoPreviousWeek
                    ? () {
                        setState(() {
                          selectedDate = selectedDate.subtract(
                            Duration(days: 7),
                          );
                        });
                      }
                    : null,
                icon: Icon(Icons.arrow_back_ios_new),
              ),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    selectedDate = DateTime.now();
                  });
                },
                child: Text("Current Week"),
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    selectedDate = selectedDate.add(Duration(days: 7));
                  });
                },
                icon: Icon(Icons.arrow_forward_ios),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
