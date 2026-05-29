import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../utils/datetime_utils.dart';
import 'schedule_meeting_page.dart'; 
 
 class MeetingsDashboardPage extends StatefulWidget { 
   const MeetingsDashboardPage({super.key}); 
 
   @override 
   State<MeetingsDashboardPage> createState() => _MeetingsDashboardPageState(); 
 } 
 
 class _MeetingsDashboardPageState extends State<MeetingsDashboardPage> { 
 
   List meetings = []; 
   bool loading = true; 
 
   int totalMeetings = 0; 
   int todayMeetings = 0; 
   int upcomingMeetings = 0; 
 
   @override 
   void initState() { 
     super.initState(); 
     loadMeetings(); 
   } 
 
   Future<void> loadMeetings() async { 
     try { 
       final api = ApiClient(); 
       final res = await api.get('meetings'); 
 
       final data = res['data']; 

      setState(() { 
        meetings = data; 
        totalMeetings = data.length; 

        todayMeetings = data.where((m) { 
         return DateTimeUtils.isToday(m['meeting_date']); 
       }).length; 

       upcomingMeetings = data.where((m) { 
         return DateTimeUtils.isUpcoming(m['meeting_date']); 
       }).length; 

        loading = false; 
      }); 
     } catch (e) { 
       debugPrint(e.toString()); 
       setState(() => loading = false); 
     } 
   } 

   Future<void> deleteMeeting(String id) async { 
   try { 
       final api = ApiClient.instance; 
       await api.delete('meetings/$id'); 
 
       setState(() { 
         meetings.removeWhere((m) => m['id'] == id); 
       }); 
 
       if (!mounted) return;
       ScaffoldMessenger.of(context).showSnackBar( 
         const SnackBar(content: Text("Meeting deleted")), 
       ); 
 
     } catch (e) { 
       debugPrint(e.toString()); 
     } 
   } 
 
   Widget statCard(String title, int value, IconData icon, List<Color> gradient) { 
     return Expanded( 
       child: Container( 
         margin: const EdgeInsets.symmetric(horizontal: 6), 
         padding: const EdgeInsets.all(16), 
         decoration: BoxDecoration( 
           gradient: LinearGradient(colors: gradient), 
           borderRadius: BorderRadius.circular(18), 
           boxShadow: [ 
             BoxShadow( 
               color: gradient.last.withAlpha((255 * 0.4).round()), 
               blurRadius: 10, 
               offset: const Offset(0,4), 
             ) 
           ], 
         ), 
         child: Row( 
           children: [ 
             CircleAvatar( 
               backgroundColor: Colors.white, 
               child: Icon(icon, color: gradient.last), 
             ), 
             const SizedBox(width: 10), 
             Expanded(
               child: Column( 
                 crossAxisAlignment: CrossAxisAlignment.start, 
                 children: [ 
                   Text(title, 
                       style: const TextStyle( 
                           color: Colors.white70, fontSize: 10),
                       overflow: TextOverflow.ellipsis), 
                   Text(value.toString(), 
                       style: const TextStyle( 
                           color: Colors.white, 
                           fontSize: 18, 
                           fontWeight: FontWeight.bold)) 
                 ], 
               ),
             ) 
           ], 
         ), 
       ), 
     ); 
   } 
 
   Widget meetingTable() { 
 
     if (meetings.isEmpty) { 
       return const Padding( 
         padding: EdgeInsets.all(40), 
         child: Center(child: Text("No meetings found")), 
       ); 
     } 
 
     return SingleChildScrollView( 
       scrollDirection: Axis.horizontal, 
       child: DataTable( 
         columnSpacing: 30, 
         columns: const [ 
           DataColumn(label: Text("Student")), 
           DataColumn(label: Text("Email")), 
           DataColumn(label: Text("Phone")), 
           DataColumn(label: Text("Meeting Date")), 
           DataColumn(label: Text("Stage")), 
           DataColumn(label: Text("Duration")), 
           DataColumn(label: Text("Actions")), 
         ], 
         rows: meetings.map((m) { 
           return DataRow( 
             cells: [ 
               DataCell(Text(m['lead_name'] ?? 'Student')), 
              DataCell(Text(m['email'] ?? '-')), 
              DataCell(Text(m['mobile'] ?? '-')), 
              DataCell(Text(DateTimeUtils.format(m['meeting_date']))), 
              DataCell(Text(m['meeting_type'] ?? 'Consultation')), 
              DataCell(Text("${m['duration_minutes'] ?? 0} min")), 
              DataCell(Row( 
                children: [ 
                  IconButton( 
                    icon: const Icon(Icons.edit, color: Colors.blue), 
                    onPressed: () {}, 
                  ), 
                  IconButton( 
                    icon: const Icon(Icons.delete, color: Colors.red), 
                    onPressed: () => deleteMeeting(m['id']), 
                  ), 
                ], 
              )), 
            ], 
          ); 
        }).toList(), 
      ), 
    ); 
  } 

  @override 
  Widget build(BuildContext context) { 

    return Scaffold( 

      backgroundColor: const Color(0xfff6f7fb), 

      appBar: AppBar( 
        backgroundColor: Colors.white, 
        elevation: 1, 
        iconTheme: const IconThemeData(color: Colors.black), 
        title: const Text( 
          "Scheduled Meetings", 
          style: TextStyle( 
              color: Colors.black, 
              fontWeight: FontWeight.bold), 
        ), 
      ), 
 
       floatingActionButton: FloatingActionButton.extended( 
         backgroundColor: Colors.indigo, 
         icon: const Icon(Icons.calendar_today), 
         label: const Text("Schedule Meeting"), 
         onPressed: () { 
           Navigator.push( 
             context, 
             MaterialPageRoute( 
               builder: (_) => const ScheduleMeetingPage(), 
             ), 
           ); 
         }, 
       ), 
 
       body: loading 
           ? const Center(child: CircularProgressIndicator()) 
           : SingleChildScrollView( 
               padding: const EdgeInsets.all(16), 
               child: Column( 
                 children: [ 
 
                   Row( 
                     children: [ 
                       statCard("Total Meetings", totalMeetings, Icons.calendar_month, [Colors.blue.shade400, Colors.blue.shade700]),
                       statCard("Today's Meetings", todayMeetings, Icons.event, [Colors.green.shade400, Colors.green.shade700]),
                       statCard("Upcoming Meetings", upcomingMeetings, Icons.schedule, [Colors.orange.shade400, Colors.orange.shade700]), 
                     ], 
                   ), 
 
                   const SizedBox(height: 20), 
 
                   TextField( 
                     decoration: InputDecoration( 
                       hintText: "Search", 
                       prefixIcon: const Icon(Icons.search), 
                       filled: true, 
                       fillColor: Colors.white, 
                       border: OutlineInputBorder( 
                           borderRadius: BorderRadius.circular(14), 
                           borderSide: BorderSide.none), 
                     ), 
                   ), 
 
                   const SizedBox(height: 20), 
 
                   Container( 
                     padding: const EdgeInsets.all(16), 
                     decoration: BoxDecoration( 
                       color: Colors.white, 
                       borderRadius: BorderRadius.circular(20), 
                       boxShadow: [ 
                         BoxShadow( 
                           color: Colors.black12, 
                           blurRadius: 15, 
                           offset: Offset(0,6), 
                         ) 
                       ], 
                     ), 
                     child: meetingTable(), 
                   ), 
                 ], 
               ), 
             ), 
     ); 
   } 
 }