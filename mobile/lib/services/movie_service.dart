import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/movie.model.dart';

class MovieService {
  static const String _baseUrl = 'https://api.themoviedb.org/3';
  
  // Read TMDB API Key from environment variables
  static const String _apiKey = String.fromEnvironment('TMDB_API_KEY', defaultValue: '');

  // Keys for caching
  static const String _nowPlayingCacheKey = 'tmdb_now_playing_cache';
  static const String _upcomingCacheKey = 'tmdb_upcoming_cache';
  static const String _cacheTimeKey = 'tmdb_cache_time';
  static const int _cacheDurationHours = 6;

  static Future<List<MovieModel>> getNowPlayingMovies({int retryCount = 3}) async {
    return _fetchMoviesWithCache(
      endpoint: '/movie/now_playing',
      cacheKey: _nowPlayingCacheKey,
      retryCount: retryCount,
    );
  }

  static Future<List<MovieModel>> getUpcomingMovies({int retryCount = 3}) async {
    return _fetchMoviesWithCache(
      endpoint: '/movie/upcoming',
      cacheKey: _upcomingCacheKey,
      retryCount: retryCount,
    );
  }

  static Future<List<MovieModel>> _fetchMoviesWithCache({
    required String endpoint,
    required String cacheKey,
    required int retryCount,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    
    final lastCacheTimeMs = prefs.getInt(_cacheTimeKey) ?? 0;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final cacheAgeHours = (nowMs - lastCacheTimeMs) / (1000 * 60 * 60);
    
    final cachedData = prefs.getString(cacheKey);

    // If cache exists and is fresh (less than 6 hours), return cached data
    if (cachedData != null && cacheAgeHours < _cacheDurationHours) {
      try {
        return _parseMoviesJson(cachedData);
      } catch (e) {
        debugPrint('Cache parsing failed, fetching fresh: $e');
      }
    }

    // Try fetching from API with retry logic
    try {
      if (_apiKey.isEmpty) {
        // If API Key is not set, we'll try mock fallback data if cache is empty
        throw Exception('TMDB_API_KEY environment variable is not configured.');
      }

      final response = await _fetchWithRetry(
        url: '$_baseUrl$endpoint?api_key=$_apiKey&language=en-US&page=1',
        retries: retryCount,
      );

      if (response.statusCode == 200) {
        final body = response.body;
        // Save to cache
        await prefs.setString(cacheKey, body);
        await prefs.setInt(_cacheTimeKey, nowMs);
        return _parseMoviesJson(body);
      } else {
        throw Exception('TMDB API Error: Status ${response.statusCode}');
      }
    } catch (e) {
      // Fallback to cache if offline or error occurs
      debugPrint('Failed to load live TMDB movies: $e');
      if (cachedData != null) {
        return _parseMoviesJson(cachedData);
      }
      return _getMockMovies(endpoint);
    }
  }

  static List<MovieModel> _parseMoviesJson(String jsonStr) {
    final Map<String, dynamic> data = jsonDecode(jsonStr);
    final List results = data['results'] ?? [];
    return results.map((e) => MovieModel.fromJson(e)).toList();
  }

  static Future<http.Response> _fetchWithRetry({
    required String url,
    required int retries,
    Duration delay = const Duration(seconds: 1),
  }) async {
    for (int i = 0; i < retries; i++) {
      try {
        final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 8));
        return response;
      } on SocketException {
        if (i == retries - 1) rethrow;
        await Future.delayed(delay * (i + 1));
      } on http.ClientException {
        if (i == retries - 1) rethrow;
        await Future.delayed(delay * (i + 1));
      } catch (e) {
        if (i == retries - 1) rethrow;
        await Future.delayed(delay * (i + 1));
      }
    }
    throw const SocketException('No Internet Connection');
  }

  static Future<Map<String, dynamic>> getMovieDetailsExtra(int movieId) async {
    try {
      if (_apiKey.isEmpty) {
        return _getMockDetailsExtra(movieId);
      }

      final creditsRes = await http.get(Uri.parse('$_baseUrl/movie/$movieId/credits?api_key=$_apiKey'));
      final videosRes = await http.get(Uri.parse('$_baseUrl/movie/$movieId/videos?api_key=$_apiKey'));
      final similarRes = await http.get(Uri.parse('$_baseUrl/movie/$movieId/similar?api_key=$_apiKey'));

      final Map<String, dynamic> extra = {};

      if (creditsRes.statusCode == 200) {
        final credits = jsonDecode(creditsRes.body);
        final List castList = credits['cast'] ?? [];
        final List crewList = credits['crew'] ?? [];
        
        extra['cast'] = castList.take(6).map((c) => {
          'name': c['name'] ?? '',
          'character': c['character'] ?? '',
          'profileUrl': c['profile_path'] != null ? 'https://image.tmdb.org/t/p/w185${c['profile_path']}' : ''
        }).toList();

        final director = crewList.firstWhere((c) => c['job'] == 'Director', orElse: () => null);
        extra['director'] = director != null ? director['name'] : 'Unknown Director';
      } else {
        extra['cast'] = _getMockDetailsExtra(movieId)['cast'];
        extra['director'] = 'Unknown Director';
      }

      if (videosRes.statusCode == 200) {
        final videos = jsonDecode(videosRes.body);
        final List results = videos['results'] ?? [];
        final trailer = results.firstWhere((v) => v['site'] == 'YouTube' && v['type'] == 'Trailer', orElse: () => null);
        extra['trailerUrl'] = trailer != null ? 'https://www.youtube.com/watch?v=${trailer['key']}' : '';
      } else {
        extra['trailerUrl'] = 'https://www.youtube.com/watch?v=TcMBFSGVi1c';
      }

      if (similarRes.statusCode == 200) {
        extra['similar'] = _parseMoviesJson(similarRes.body).take(5).toList();
      } else {
        extra['similar'] = <MovieModel>[];
      }

      extra['shows'] = _getMockShows();
      return extra;
    } catch (_) {
      return _getMockDetailsExtra(movieId);
    }
  }

  static Map<String, dynamic> _getMockDetailsExtra(int movieId) {
    return {
      'cast': [
        {'name': 'Robert Downey Jr.', 'character': 'Tony Stark', 'profileUrl': 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=120'},
        {'name': 'Scarlett Johansson', 'character': 'Natasha Romanoff', 'profileUrl': 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=120'},
        {'name': 'Chris Evans', 'character': 'Steve Rogers', 'profileUrl': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=120'},
        {'name': 'Mark Ruffalo', 'character': 'Bruce Banner', 'profileUrl': 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=120'},
      ],
      'director': 'Anthony & Joe Russo',
      'trailerUrl': 'https://www.youtube.com/watch?v=TcMBFSGVi1c',
      'similar': <MovieModel>[],
      'shows': _getMockShows()
    };
  }

  static List<Map<String, dynamic>> _getMockShows() {
    return [
      {
        'cinema': 'PVR Director\'s Cut, Ambience Mall',
        'times': ['11:00 AM', '2:30 PM', '6:00 PM', '9:30 PM'],
        'price': 450.0
      },
      {
        'cinema': 'INOX Gold Class, Galleria',
        'times': ['12:15 PM', '3:45 PM', '7:15 PM', '10:45 PM'],
        'price': 380.0
      },
      {
        'cinema': 'Cinepolis VIP, World Mark',
        'times': ['1:00 PM', '4:30 PM', '8:00 PM', '11:15 PM'],
        'price': 420.0
      }
    ];
  }

  static List<MovieModel> _getMockMovies(String endpoint) {
    return [
      MovieModel(
        id: 101,
        title: 'Deadpool & Wolverine',
        overview: 'A weary Wolverine finds himself recovering from his injuries when he crosses paths with a loudmouth Deadpool.',
        posterUrl: 'https://image.tmdb.org/t/p/w500/8cdWv56xpEAjjaF82RjxnR3n6hO.jpg',
        backdropUrl: 'https://image.tmdb.org/t/p/w780/y5Z0j9BG17H2h5HjG0r8p1mO1dO.jpg',
        releaseDate: '2024-07-26',
        rating: 8.2,
        genres: const ['Action', 'Comedy', 'Sci-Fi'],
        language: 'en',
        runtime: 127,
        popularity: 120.0,
      ),
      MovieModel(
        id: 102,
        title: 'Dune: Part Two',
        overview: 'Paul Atreides unites with Chani and the Fremen while seeking revenge against the conspirators who destroyed his family.',
        posterUrl: 'https://image.tmdb.org/t/p/w500/czembWBv008cqiVYZuV0tV51IuT.jpg',
        backdropUrl: 'https://image.tmdb.org/t/p/w780/xOMo8BRK7PzsJ24OcJrbIyCJ79m.jpg',
        releaseDate: '2024-03-01',
        rating: 8.4,
        genres: const ['Sci-Fi', 'Adventure', 'Drama'],
        language: 'en',
        runtime: 166,
        popularity: 98.0,
      ),
      MovieModel(
        id: 103,
        title: 'Oppenheimer',
        overview: 'The story of J. Robert Oppenheimer\'s role in the development of the atomic bomb during World War II.',
        posterUrl: 'https://image.tmdb.org/t/p/w500/8Gxv2wY4mH6W5a3KG8Es2Lgya2b.jpg',
        backdropUrl: 'https://image.tmdb.org/t/p/w780/fm6q0o4cr8uJEqxJZNSCOEtFO75.jpg',
        releaseDate: '2023-07-21',
        rating: 8.9,
        genres: const ['Biography', 'Drama', 'History'],
        language: 'en',
        runtime: 180,
        popularity: 85.0,
      ),
      MovieModel(
        id: 104,
        title: 'Interstellar',
        overview: 'The adventures of a group of explorers who make use of a newly discovered wormhole to surpass the limitations on human space travel.',
        posterUrl: 'https://image.tmdb.org/t/p/w500/gEU2QvIPtHG3RKQbbte6zIFvi2t.jpg',
        backdropUrl: 'https://image.tmdb.org/t/p/w780/xJHoknOdg5HG6qZ4OIc1wz1vjjs.jpg',
        releaseDate: '2014-11-07',
        rating: 8.6,
        genres: const ['Sci-Fi', 'Drama', 'Adventure'],
        language: 'en',
        runtime: 169,
        popularity: 75.0,
      ),
    ];
  }
}
