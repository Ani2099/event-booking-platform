import 'dart:convert';

class MovieModel {
  final int id;
  final String title;
  final String overview;
  final String posterUrl;
  final String backdropUrl;
  final String releaseDate;
  final double rating;
  final List<String> genres;
  final String language;
  final int runtime;
  final double popularity;

  MovieModel({
    required this.id,
    required this.title,
    required this.overview,
    required this.posterUrl,
    required this.backdropUrl,
    required this.releaseDate,
    required this.rating,
    required this.genres,
    required this.language,
    required this.runtime,
    required this.popularity,
  });

  factory MovieModel.fromJson(Map<String, dynamic> json) {
    List<String> parsedGenres = [];
    if (json['genres'] != null) {
      if (json['genres'] is List) {
        parsedGenres = (json['genres'] as List).map((e) {
          if (e is Map && e['name'] != null) {
            return e['name'].toString();
          }
          return e.toString();
        }).toList();
      }
    } else if (json['genre_ids'] is List) {
      final ids = json['genre_ids'] as List;
      parsedGenres = ids.map((id) => _mapGenreIdToName(id)).toList();
    } else if (json['genres_list'] is List) {
      parsedGenres = (json['genres_list'] as List).map((e) => e.toString()).toList();
    }

    final posterPath = json['poster_path'] as String?;
    final backdropPath = json['backdrop_path'] as String?;

    return MovieModel(
      id: json['id'] ?? 0,
      title: json['title'] ?? json['original_title'] ?? '',
      overview: json['overview'] ?? '',
      posterUrl: posterPath != null ? 'https://image.tmdb.org/t/p/w500$posterPath' : (json['posterUrl'] ?? ''),
      backdropUrl: backdropPath != null ? 'https://image.tmdb.org/t/p/w780$backdropPath' : (json['backdropUrl'] ?? ''),
      releaseDate: json['release_date'] ?? (json['releaseDate'] ?? ''),
      rating: (json['vote_average'] as num?)?.toDouble() ?? (json['rating'] as num?)?.toDouble() ?? 0.0,
      genres: parsedGenres,
      language: json['original_language'] ?? (json['language'] ?? 'en'),
      runtime: json['runtime'] ?? 0,
      popularity: (json['popularity'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'overview': overview,
      'posterUrl': posterUrl,
      'backdropUrl': backdropUrl,
      'releaseDate': releaseDate,
      'rating': rating,
      'genres_list': genres,
      'language': language,
      'runtime': runtime,
      'popularity': popularity,
    };
  }

  static String _mapGenreIdToName(dynamic id) {
    final map = {
      28: 'Action',
      12: 'Adventure',
      16: 'Animation',
      35: 'Comedy',
      80: 'Crime',
      99: 'Documentary',
      18: 'Drama',
      10751: 'Family',
      14: 'Fantasy',
      36: 'History',
      27: 'Horror',
      10402: 'Music',
      9648: 'Mystery',
      10749: 'Romance',
      878: 'Science Fiction',
      10770: 'TV Movie',
      53: 'Thriller',
      10752: 'War',
      37: 'Western',
    };
    return map[id] ?? 'Other';
  }
}
