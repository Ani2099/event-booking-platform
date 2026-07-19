import 'package:flutter/material.dart';
import '../models/movie.model.dart';
import 'movie_service.dart';

class MovieProvider extends ChangeNotifier {
  List<MovieModel> _nowPlayingMovies = [];
  List<MovieModel> _upcomingMovies = [];
  bool _isLoading = false;
  String? _error;
  bool _isOffline = false;

  List<MovieModel> get nowPlayingMovies => _nowPlayingMovies;
  List<MovieModel> get upcomingMovies => _upcomingMovies;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isOffline => _isOffline;

  MovieProvider() {
    loadMovies();
  }

  Future<void> loadMovies() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        MovieService.getNowPlayingMovies(),
        MovieService.getUpcomingMovies(),
      ]);

      _nowPlayingMovies = results[0];
      _upcomingMovies = results[1];
      _isOffline = false;
      _error = null;
    } catch (e) {
      _error = e.toString();
      _isOffline = e.toString().contains('SocketException') || 
                  e.toString().contains('Connection') || 
                  e.toString().contains('Network');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    await loadMovies();
  }
}
