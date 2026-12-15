import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/auth/auth_cubit.dart';
import '../models/show.dart';
import '../services/show_service.dart';
import 'details_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _showService = ShowService();
  final _searchController = TextEditingController();

  late final Stream<List<ShowModel>> _showsStream;

  String _query = '';

  @override
  void initState() {
    super.initState();
    _showsStream = _showService.getLatestShows();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shows'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => context.read<AuthCubit>().logout(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search shows by title',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<ShowModel>>(
              stream: _showsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('Could not load shows.\n${snapshot.error}'),
                    ),
                  );
                }

                final shows = snapshot.data ?? [];
                final filtered = _showService.searchByTitle(shows, _query);

                if (filtered.isEmpty) {
                  return Center(
                    child: Text(
                      _query.isEmpty
                          ? 'No shows yet.'
                          : 'No shows match "$_query".',
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    return _ShowCard(show: filtered[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ShowCard extends StatelessWidget {
  final ShowModel show;

  const _ShowCard({required this.show});

  Widget _placeholder() {
    return const SizedBox(
      width: 80,
      height: 80,
      child: Icon(Icons.image_not_supported),
    );
  }

  Widget _buildImage() {
    if (show.imageBase64.isEmpty) return _placeholder();
    try {
      return Image.memory(
        base64Decode(show.imageBase64),
        width: 80,
        height: 80,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _placeholder(),
      );
    } catch (_) {
      return _placeholder();
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = show.showDate;
    final dateText = '${d.day}/${d.month}/${d.year}';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: _buildImage(),
        ),
        title: Text(show.title),
        subtitle: Text(dateText),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ShowDetailsScreen(showId: show.id),
            ),
          );
        },
      ),
    );
  }
}