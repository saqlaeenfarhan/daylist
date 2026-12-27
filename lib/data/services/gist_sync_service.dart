import 'dart:convert';

import 'package:http/http.dart' as http;

class GistSyncException implements Exception {
  const GistSyncException(this.message);
  final String message;

  @override
  String toString() => message;
}

class RemoteGistPayload {
  const RemoteGistPayload({
    required this.gistId,
    required this.content,
    required this.gistUpdatedAt,
  });

  final String gistId;
  final String content;
  final DateTime gistUpdatedAt;
}

abstract class GistSyncService {
  Future<String?> findExistingDaylistGist(String token);
  Future<String> createSecretGist({
    required String token,
    required String jsonContent,
  });
  Future<RemoteGistPayload> fetchGist({
    required String token,
    required String gistId,
  });
  Future<void> updateGist({
    required String token,
    required String gistId,
    required String jsonContent,
  });
}

class GitHubGistSyncService implements GistSyncService {
  GitHubGistSyncService({http.Client? client})
      : _client = client ?? http.Client();

  static const String fileName = 'daylist_sync.json';
  static const String _baseUrl = 'https://api.github.com/gists';

  final http.Client _client;

  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer ${token.trim()}',
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
        'Content-Type': 'application/json',
      };

  @override
  Future<String?> findExistingDaylistGist(String token) async {
    final response = await _client.get(
      Uri.parse('$_baseUrl?per_page=100'),
      headers: _headers(token),
    );
    _throwIfError(response);

    final decoded = jsonDecode(response.body);
    if (decoded is! List) return null;

    for (final item in decoded) {
      if (item is! Map<String, dynamic>) continue;
      final files = item['files'];
      if (files is Map<String, dynamic> && files.containsKey(fileName)) {
        final id = item['id'] as String?;
        if (id != null && id.isNotEmpty) return id;
      }
    }
    return null;
  }

  @override
  Future<String> createSecretGist({
    required String token,
    required String jsonContent,
  }) async {
    final response = await _client.post(
      Uri.parse(_baseUrl),
      headers: _headers(token),
      body: jsonEncode({
        'description': 'Daylist Sync Backup (Private)',
        'public': false,
        'files': {
          fileName: {'content': jsonContent},
        },
      }),
    );
    _throwIfError(response);

    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic> && decoded['id'] is String) {
      return decoded['id'] as String;
    }
    throw const GistSyncException('GitHub did not return a Gist ID.');
  }

  @override
  Future<RemoteGistPayload> fetchGist({
    required String token,
    required String gistId,
  }) async {
    final response = await _client.get(
      Uri.parse('$_baseUrl/${gistId.trim()}'),
      headers: _headers(token),
    );
    _throwIfError(response);

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const GistSyncException('Unexpected response from GitHub Gist.');
    }

    final files = decoded['files'];
    if (files is! Map<String, dynamic> || !files.containsKey(fileName)) {
      throw const GistSyncException(
        'Selected Gist does not contain $fileName.',
      );
    }

    final fileEntry = files[fileName] as Map<String, dynamic>;
    String? content = fileEntry['content'] as String?;
    final truncated = fileEntry['truncated'] as bool? ?? false;
    final rawUrl = fileEntry['raw_url'] as String?;

    if ((content == null || truncated) && rawUrl != null) {
      final rawResp = await _client.get(
        Uri.parse(rawUrl),
        headers: _headers(token),
      );
      _throwIfError(rawResp);
      content = rawResp.body;
    }

    if (content == null || content.trim().isEmpty) {
      throw const GistSyncException('Remote Gist file is empty.');
    }

    final updatedAt =
        DateTime.tryParse(decoded['updated_at'] as String? ?? '') ??
            DateTime.now().toUtc();

    return RemoteGistPayload(
      gistId: gistId.trim(),
      content: content,
      gistUpdatedAt: updatedAt,
    );
  }

  @override
  Future<void> updateGist({
    required String token,
    required String gistId,
    required String jsonContent,
  }) async {
    final response = await _client.patch(
      Uri.parse('$_baseUrl/${gistId.trim()}'),
      headers: _headers(token),
      body: jsonEncode({
        'files': {
          fileName: {'content': jsonContent},
        },
      }),
    );
    _throwIfError(response);
  }

  void _throwIfError(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;

    if (response.statusCode == 401) {
      throw const GistSyncException(
        'GitHub token rejected (401). Make sure your token has Gist read/write permission.',
      );
    }
    if (response.statusCode == 403) {
      throw const GistSyncException(
        'Access denied (403). Verify your GitHub token has Gist write access.',
      );
    }
    if (response.statusCode == 404) {
      throw const GistSyncException(
        'Gist not found (404). Leave Gist ID blank to auto-find or create one.',
      );
    }

    throw GistSyncException(
      'GitHub sync failed (HTTP ${response.statusCode}). Check your internet connection.',
    );
  }
}

class NoOpGistSyncService implements GistSyncService {
  const NoOpGistSyncService();

  @override
  Future<String?> findExistingDaylistGist(String token) async => null;

  @override
  Future<String> createSecretGist({
    required String token,
    required String jsonContent,
  }) async =>
      'mock_gist_id';

  @override
  Future<RemoteGistPayload> fetchGist({
    required String token,
    required String gistId,
  }) async {
    throw const GistSyncException('Sync disabled in test environment.');
  }

  @override
  Future<void> updateGist({
    required String token,
    required String gistId,
    required String jsonContent,
  }) async {}
}
