import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/admin_helper.dart';
import 'add_organization_wizard_screen.dart';
import 'edit_organization_screen.dart';

class OrganizationsManagementScreen extends StatefulWidget {
  const OrganizationsManagementScreen({super.key});

  @override
  State<OrganizationsManagementScreen> createState() => _OrganizationsManagementScreenState();
}

class _OrganizationsManagementScreenState extends State<OrganizationsManagementScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Organizations Management'),
        backgroundColor: const Color(0xFFFFA500),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AddOrganizationWizardScreen(),
                ),
              );
              if (result == true) {
                setState(() {});
              }
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: AdminHelper.getAllOrganizations(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No organizations found'));
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth > 600) {
                // Desktop: Table view
                return _buildTableView(snapshot.data!.docs);
              } else {
                // Mobile: List view
                return _buildListView(snapshot.data!.docs);
              }
            },
          );
        },
      ),
    );
  }

  Widget _buildTableView(List<QueryDocumentSnapshot> docs) {
    final screenWidth = MediaQuery.of(context).size.width;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: screenWidth > 1000 ? screenWidth : 1000,
        child: DataTable(
          columnSpacing: 20,
          columns: const [
            DataColumn(label: Text('Name')),
            DataColumn(label: Text('Owner')),
            DataColumn(label: Text('Email')),
            DataColumn(label: Text('Phone')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rows: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final name = data['org_name'] ?? data['name'] ?? 'Unknown';
            final owner = data['owner_name'] ?? '';
            final email = data['email'] ?? '';
            final phone = data['phone'] ?? '';
            final isBlocked = data['is_blocked'] == true;
            final isActive = data['is_active'] == true;

            return DataRow(
              cells: [
                DataCell(SizedBox(width: 120, child: Text(name, overflow: TextOverflow.ellipsis))),
                DataCell(SizedBox(width: 120, child: Text(owner, overflow: TextOverflow.ellipsis))),
                DataCell(SizedBox(width: 180, child: Text(email, overflow: TextOverflow.ellipsis))),
                DataCell(SizedBox(width: 120, child: Text(phone, overflow: TextOverflow.ellipsis))),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isBlocked)
                        const Icon(Icons.block, color: Colors.red, size: 16)
                      else if (isActive)
                        const Icon(Icons.check_circle, color: Colors.green, size: 16)
                      else
                        const Icon(Icons.cancel, color: Colors.grey, size: 16),
                      const SizedBox(width: 4),
                      Text(isBlocked ? 'Blocked' : isActive ? 'Active' : 'Inactive'),
                    ],
                  ),
                ),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, size: 18),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EditOrganizationScreen(orgId: doc.id),
                            ),
                          );
                          if (result == true) {
                            setState(() {});
                          }
                        },
                      ),
                      IconButton(
                        icon: Icon(
                          isBlocked ? Icons.check_circle : Icons.block,
                          size: 18,
                          color: isBlocked ? Colors.green : Colors.red,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () async {
                          if (isBlocked) {
                            await AdminHelper.unblockOrganization(doc.id);
                          } else {
                            await AdminHelper.blockOrganization(doc.id);
                          }
                          setState(() {});
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => _showDeleteDialog(doc.id, name),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildListView(List<QueryDocumentSnapshot> docs) {
    return ListView.builder(
      itemCount: docs.length,
      itemBuilder: (context, index) {
        final doc = docs[index];
        final data = doc.data() as Map<String, dynamic>;
        final name = data['org_name'] ?? data['name'] ?? 'Unknown';
        final owner = data['owner_name'] ?? '';
        final email = data['email'] ?? '';
        final phone = data['phone'] ?? '';
        final isBlocked = data['is_blocked'] == true;
        final isActive = data['is_active'] == true;

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: ListTile(
            title: Text(name),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Owner: $owner'),
                Text('Email: $email'),
                Text('Phone: $phone'),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (isBlocked)
                      const Icon(Icons.block, color: Colors.red, size: 16)
                    else if (isActive)
                      const Icon(Icons.check_circle, color: Colors.green, size: 16)
                    else
                      const Icon(Icons.cancel, color: Colors.grey, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      isBlocked ? 'Blocked' : isActive ? 'Active' : 'Inactive',
                      style: TextStyle(
                        color: isBlocked ? Colors.red : isActive ? Colors.green : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            trailing: PopupMenuButton(
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Text('Edit'),
                ),
                PopupMenuItem(
                  value: isBlocked ? 'unblock' : 'block',
                  child: Text(isBlocked ? 'Unblock' : 'Block'),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete', style: TextStyle(color: Colors.red)),
                ),
              ],
              onSelected: (value) async {
                if (value == 'edit') {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditOrganizationScreen(orgId: doc.id),
                    ),
                  );
                  if (result == true) {
                    setState(() {});
                  }
                } else if (value == 'block') {
                  await AdminHelper.blockOrganization(doc.id);
                  setState(() {});
                } else if (value == 'unblock') {
                  await AdminHelper.unblockOrganization(doc.id);
                  setState(() {});
                } else if (value == 'delete') {
                  _showDeleteDialog(doc.id, name);
                }
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> _showDeleteDialog(String orgId, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Organization'),
        content: Text('Are you sure you want to delete "$name"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await AdminHelper.deleteOrganization(orgId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Organization deleted successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting organization: $e')),
          );
        }
      }
    }
  }
}

