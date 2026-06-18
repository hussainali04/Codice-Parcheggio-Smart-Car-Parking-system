import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SearchHistoryScreen extends StatefulWidget {
  const SearchHistoryScreen({super.key});

  @override
  State<SearchHistoryScreen> createState() => _SearchHistoryScreenState();
}

class _SearchHistoryScreenState extends State<SearchHistoryScreen> {
  @override
  Widget build(BuildContext context) {
      final Color backgroundColor = const Color(0xFFF5F5F5);
      final Color cardColor = Colors.white;
      final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF333333)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Search History',
          style: TextStyle(color: Color(0xFF333333)),
        ),
        actions: [
          if (user != null)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Color(0xFF333333)),
              onPressed: () => _showDeleteAllDialog(context),
            ),
        ],
      ),
      body: user == null
          ? const Center(child: Text('Please log in to view search history'))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('search_history')
                  .where('user_id', isEqualTo: user.uid)
                  .limit(50)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text('No search history found'),
                  );
                }

                // Sort documents by timestamp in memory (descending - newest first)
                final sortedDocs = snapshot.data!.docs.toList()
                  ..sort((a, b) {
                    final aTimestamp = (a.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
                    final bTimestamp = (b.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
                    if (aTimestamp == null && bTimestamp == null) return 0;
                    if (aTimestamp == null) return 1;
                    if (bTimestamp == null) return -1;
                    return bTimestamp.compareTo(aTimestamp); // Descending order
                  });

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: sortedDocs.length,
                  itemBuilder: (context, index) {
                    final doc = sortedDocs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final location = data['location'] ?? 'Unknown';
                    final timestamp = data['timestamp'] as Timestamp?;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const Icon(Icons.location_on, color: Color(0xFFFFA500)),
                        title: Text(location),
                        subtitle: timestamp != null
                            ? Text(
                                '${timestamp.toDate().toString().split('.')[0]}',
                              )
                            : null,
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => _deleteSearchItem(context, doc.id),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }

  void _deleteSearchItem(BuildContext context, String docId) {
    FirebaseFirestore.instance
        .collection('search_history')
        .doc(docId)
        .delete()
        .then((_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Search item deleted')),
      );
    }).catchError((error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $error')),
      );
    });
  }

  void _showDeleteAllDialog(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Delete All'),
          content: const Text('Are you sure you want to delete all search history?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                final batch = FirebaseFirestore.instance.batch();
                final snapshot = await FirebaseFirestore.instance
                    .collection('search_history')
                    .where('user_id', isEqualTo: user.uid)
                    .get();

                for (var doc in snapshot.docs) {
                  batch.delete(doc.reference);
                }

                await batch.commit();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('All search history deleted')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete All'),
            ),
          ],
        );
      },
    );
  }
}
