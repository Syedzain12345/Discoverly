
import 'dart:convert';
import 'package:http/http.dart' as http;

class RecipeService {
  Future<List<Map<String, String>>> fetchRecipes({
    String query = 'chicken',
  }) async {
    final url = Uri.https(
      'www.themealdb.com',
      '/api/json/v1/1/search.php',
      {'s': query},
    );

    final response = await http.get(url);

    if (response.statusCode != 200) {
      throw Exception('Failed to load recipes');
    }

    final data = jsonDecode(response.body);
    final meals = data['meals'] as List<dynamic>? ?? [];

    return meals.map((meal) {
      return {
        'id': meal['idMeal']?.toString() ?? '',
        'name': meal['strMeal']?.toString() ?? 'Unknown Recipe',
        'category': meal['strCategory']?.toString() ?? 'Recipe',
        'emoji': '🍽️',
        'image': meal['strMealThumb']?.toString() ?? '',
        'instructions': meal['strInstructions']?.toString() ?? '',
      };
    }).toList();
  }
}
