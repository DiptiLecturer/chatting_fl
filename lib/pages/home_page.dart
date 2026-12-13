
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';


import '../data/services/auth_service.dart';
import 'chat_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final AuthService authService = AuthService();

  int selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final user = authService.currentUser!;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          selectedIndex == 0 ? 'My Profile' : 'My Friends',
        ),
        actions: [
          IconButton(
            onPressed: () async {
              await authService.signOut();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),

      body: selectedIndex == 0
          ? buildProfile(user.uid)
          : buildFriends(user.uid),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        onTap: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Friends',
          ),
        ],
      ),
    );
  }

  // PROFILE SECTION
  Widget buildProfile(String uid) {
    return StreamBuilder<DatabaseEvent>(
      stream: authService.getUserProfile(uid),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError ||
            !snapshot.data!.snapshot.exists) {
          return const Center(
            child: Text('Profile not found'),
          );
        }

        final profile = Map<String, dynamic>.from(
          snapshot.data!.snapshot.value as Map,
        );

        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircleAvatar(
                radius: 55,
                child: Icon(Icons.person, size: 60),
              ),
              const SizedBox(height: 20),

              Text(
                profile['name'] ?? 'User',
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Text(profile['email'] ?? ''),
            ],
          ),
        );
      },
    );
  }

  // FRIENDS SECTION

  Widget buildFriends(String currentUid) {
    return StreamBuilder<DatabaseEvent>(
      stream: authService.getAllUsers(),

      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Unable to load friends'),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: Text('No users found'),
          );
        }

        final users = snapshot.data!.snapshot.children
            .where((child) {
          // Ignore current user and invalid database values
          return child.key != currentUid &&
              child.value is Map;
        })
            .map((child) {
          final profile = Map<String, dynamic>.from(
            child.value as Map,
          );

          // Use Firebase child key as the actual UID
          profile['uid'] = child.key;

          return profile;
        })
            .toList();

        if (users.isEmpty) {
          return const Center(
            child: Text('No other users found'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: users.length,

          itemBuilder: (context, index) {
            final friend = users[index];

            final friendUid = friend['uid'] as String;
            final friendName = friend['name'] ?? 'User';
            final friendEmail = friend['email'] ?? '';

            return Card(
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.person),
                ),

                title: Text(friendName),
                subtitle: Text(friendEmail),

                trailing: const Icon(
                  Icons.chat_bubble_outline,
                  color: Colors.green,
                ),

                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatPage(
                        friendUid: friendUid,
                        friendName: friendName,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

}
