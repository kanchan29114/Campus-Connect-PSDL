import 'package:campus_connect/providers/auth_provider.dart';
import 'package:campus_connect/providers/post_provider.dart';
import 'package:campus_connect/services/firestore_service.dart';
import 'package:campus_connect/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

class ConnectionRequestsScreen extends ConsumerWidget {
  const ConnectionRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserId = ref.watch(authStateProvider).value?.uid;
    if (currentUserId == null) return const Scaffold();

    final requestsStream = ref.read(firestoreServiceProvider).getPendingRequests(currentUserId);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Connection Requests', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: requestsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          final requests = snapshot.data ?? [];

          if (requests.isEmpty) {
            return const Center(child: Text('No pending requests', style: TextStyle(color: Colors.white24)));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final req = requests[index];
              return _RequestTile(req: req);
            },
          );
        },
      ),
    );
  }
}

class _RequestTile extends ConsumerWidget {
  final Map<String, dynamic> req;
  const _RequestTile({required this.req});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final senderId = req['senderId'];
    final userDataAsync = ref.watch(userDataProvider(senderId));

    return userDataAsync.when(
      data: (userData) {
        final name = userData?['displayName'] ?? 'Unknown Student';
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
              CircleAvatar(backgroundColor: AppColors.primary.withOpacity(0.1), child: const Icon(Icons.person, color: AppColors.primary)),
              const SizedBox(width: 12),
              Expanded(child: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              IconButton(
                icon: const Icon(Icons.check_circle_outline_rounded, color: AppColors.primary),
                onPressed: () => ref.read(firestoreServiceProvider).acceptConnectionRequest(req['id']),
              ),
              IconButton(
                icon: const Icon(Icons.cancel_outlined, color: Colors.white24),
                onPressed: () => ref.read(firestoreServiceProvider).deleteConnection(req['id']),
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
