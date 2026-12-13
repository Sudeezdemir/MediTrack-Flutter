import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiMedicine {
  final int id;
  final String name;
  final String category;
  final String description;

  const ApiMedicine({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
  });

  factory ApiMedicine.fromMap(Map<String, dynamic> map) => ApiMedicine(
    id: map['id'] is int ? map['id'] as int : int.tryParse('${map['id']}') ?? 0,
    name: map['name'] as String,
    category: (map['category'] as String?) ?? 'Diğer',
    description: (map['description'] as String?) ?? '',
  );
}

class ApiService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  static const _medicinesUrl =
      'https://jsonplaceholder.typicode.com/posts?_limit=8';

  Future<List<ApiMedicine>> fetchMedicineCatalog() async {
    try {
      final response = await _client
          .get(Uri.parse(_medicinesUrl))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) throw Exception('API yanıtı alınamadı');
      final items = jsonDecode(response.body) as List<dynamic>;
      return items
          .asMap()
          .entries
          .map(
            (entry) => ApiMedicine(
              id: entry.key + 1,
              name: 'Örnek Katalog İlaç ${entry.key + 1}',
              category: 'Tablet',
              description: '${entry.value['title']}',
            ),
          )
          .toList();
    } catch (_) {
      return const [
        ApiMedicine(
          id: 1,
          name: 'Parasetamol',
          category: 'Tablet',
          description: 'Örnek ilaç kataloğu bilgisi',
        ),
        ApiMedicine(
          id: 2,
          name: 'İbuprofen',
          category: 'Tablet',
          description: 'Örnek ilaç kataloğu bilgisi',
        ),
        ApiMedicine(
          id: 3,
          name: 'Vitamin C',
          category: 'Kapsül',
          description: 'Örnek ilaç kataloğu bilgisi',
        ),
      ];
    }
  }
}
