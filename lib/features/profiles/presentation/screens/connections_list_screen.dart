import 'package:campus_connect/features/profiles/presentation/screens/profile_screen.dart';
import 'package:campus_connect/providers/post_provider.dart';
import 'package:campus_connect/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

class ConnectionsListScreen extends ConsumerWidget {
  final String userId;
  final bool isMe;

  const ConnectionsListScreen({super.key, required this.userId, required this.isMe});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectedIdsAsync = ref.watch(connectedUserIdsProvider(userId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Connections', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
      ),
      body: connectedIdsAsync.when(
        data: (ids) {
          if (ids.isEmpty) {
            return const Center(child: Text('No connections yet.', style: TextStyle(color: Colors.white24)));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: ids.length,
            itemBuilder: (context, index) {
              return _ConnectionTile(connectedUserId: ids[index], isMe: isMe, currentUserId: userId);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, __) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _ConnectionTile extends ConsumerWidget {
  final String connectedUserId;
  final bool isMe;
  final String currentUserId;

  const _ConnectionTile({required this.connectedUserId, required this.isMe, required this.currentUserId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userDataAsync = ref.watch(userDataProvider(connectedUserId));
    final firestore = ref.read(firestoreServiceProvider);

    return userDataAsync.when(
      data: (user) {
        if (user == null) return const SizedBox();
        final name = user['displayName'] ?? 'Unknown Student';
        final photoUrl = user['photoURL'];

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.primary.withOpacity(0.1),
                backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                child: photoUrl == null ? const Icon(Icons.person, color: AppColors.primary) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen(userId: connectedUserId))),
                child: const Text('View', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
              ),
              if (isMe)
                IconButton(
                  tooltip: 'Remove Connection',
                  icon: const Icon(Icons.person_remove_rounded, color: Colors.white24),
                  onPressed: () async {
                    final stream = firestore.getConnectionRequestStream(currentUserId, connectedUserId);
                    final doc = await stream.first;
                    if (doc != null && doc.exists) {
                      await firestore.deleteConnection(doc.id);
                    }
                  },
                ),
            ],
          ),
        );
      },
      loading: () => const SizedBox(height: 60),
      error: (_, __) => const SizedBox(),
    );
  }
}
