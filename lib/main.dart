
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'recipe_service.dart';

void main() {
  runApp(const DiscoverlyApp());
}

class DiscoverlyApp extends StatelessWidget {
  const DiscoverlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Discoverly',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF287C67),
        scaffoldBackgroundColor: const Color(0xFFF7F8F5),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;
  bool isLoading = true;
  bool apiLoading = false;

  String? apiError;

  final RecipeService recipeService = RecipeService();

  List<Map<String, String>> recipes = [];

  final Set<String> favoriteNames = {};
  final List<Map<String, String>> savedFavoriteRecipes = [];

  static const String favoritesKey = 'discoverly_favorites';

  @override
  void initState() {
    super.initState();
    initializeApp();
  }

  // Load saved favorites and then fetch recipes.
  Future<void> initializeApp() async {
    await loadFavorites();

    if (!mounted) return;

    setState(() {
      isLoading = false;
    });

    await fetchRecipes('chicken');
  }

  // Load favorites from local storage.
  Future<void> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final savedItems = prefs.getStringList(favoritesKey) ?? [];

    for (final item in savedItems) {
      try {
        if (item.startsWith('{')) {
          final decoded = jsonDecode(item);

          final recipe = Map<String, String>.from(
            decoded.map(
                  (key, value) => MapEntry(key.toString(), value.toString()),
            ),
          );

          savedFavoriteRecipes.add(recipe);

          final name = recipe['name'];
          if (name != null) {
            favoriteNames.add(name);
          }
        } else {
          // Support favorites saved by the older app version.
          favoriteNames.add(item);

          savedFavoriteRecipes.add({
            'name': item,
            'category': 'Saved Recipe',
            'emoji': '🍽️',
            'image': '',
            'instructions': '',
          });
        }
      } catch (e) {
        debugPrint('Could not load a saved favorite: $e');
      }
    }
  }

  // Save or remove a recipe from favorites.
  Future<void> toggleFavorite(Map<String, String> recipe) async {
    final name = recipe['name'];

    if (name == null) return;

    setState(() {
      if (favoriteNames.contains(name)) {
        favoriteNames.remove(name);

        savedFavoriteRecipes.removeWhere(
              (item) => item['name'] == name,
        );
      } else {
        favoriteNames.add(name);
        savedFavoriteRecipes.add(Map<String, String>.from(recipe));
      }
    });

    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(
      favoritesKey,
      savedFavoriteRecipes.map((item) => jsonEncode(item)).toList(),
    );
  }

  // Fetch recipes from TheMealDB API.
  Future<void> fetchRecipes(String query) async {
    if (query.trim().isEmpty) {
      query = 'chicken';
    }

    setState(() {
      apiLoading = true;
      apiError = null;
    });

    try {
      final result = await recipeService.fetchRecipes(query: query);

      if (!mounted) return;

      setState(() {
        recipes = result;
        apiLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        apiLoading = false;
        apiError = 'Could not load recipes. Check your internet connection.';
      });

      debugPrint('Recipe API error: $e');
    }
  }

  // Open recipe details.
  void openRecipe(Map<String, String> recipe) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RecipeDetailScreen(
          recipe: recipe,
          isFavorite: favoriteNames.contains(recipe['name']),
          onFavoriteChanged: () {
            toggleFavorite(recipe);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Row(
          children: [
            Icon(
              Icons.restaurant_menu,
              color: Color(0xFF287C67),
            ),
            SizedBox(width: 10),
            Text(
              'Discoverly',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Settings will be added later.'),
                ),
              );
            },
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : selectedIndex == 0
          ? buildHomePage()
          : selectedIndex == 1
          ? buildFavoritesPage()
          : buildProfilePage(),

      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Favorites',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // Home screen.
  Widget buildHomePage() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Discover delicious food',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Find your next favourite recipe.',
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 24),

        TextField(
          textInputAction: TextInputAction.search,
          onSubmitted: (value) {
            fetchRecipes(value.trim());
          },
          decoration: InputDecoration(
            hintText: 'Search recipes...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),

        const SizedBox(height: 25),

        const Text(
          'Popular Recipes',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 15),

        if (apiLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(30),
              child: CircularProgressIndicator(),
            ),
          )
        else if (apiError != null)
          Center(
            child: Column(
              children: [
                const Icon(
                  Icons.wifi_off,
                  size: 45,
                  color: Colors.grey,
                ),
                const SizedBox(height: 10),
                Text(apiError!),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () => fetchRecipes('chicken'),
                  child: const Text('Try Again'),
                ),
              ],
            ),
          )
        else if (recipes.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(25),
                child: Text('No recipes found. Try another search.'),
              ),
            )
          else
            ...recipes.map((recipe) {
              final name = recipe['name'] ?? 'Unknown Recipe';
              final isFavorite = favoriteNames.contains(name);
              final image = recipe['image'] ?? '';

              return Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),

                  leading: image.isNotEmpty
                      ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      image,
                      width: 65,
                      height: 65,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const SizedBox(
                          width: 65,
                          child: Center(
                            child: Text('🍽️', style: TextStyle(fontSize: 35)),
                          ),
                        );
                      },
                    ),
                  )
                      : const Text('🍽️', style: TextStyle(fontSize: 35)),

                  title: Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),

                  subtitle: Text(recipe['category'] ?? 'Recipe'),

                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => toggleFavorite(recipe),
                        icon: Icon(
                          isFavorite
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: isFavorite ? Colors.red : Colors.grey,
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 16),
                    ],
                  ),

                  onTap: () => openRecipe(recipe),
                ),
              );
            }),
      ],
    );
  }

  // Favorites screen.
  Widget buildFavoritesPage() {
    if (savedFavoriteRecipes.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.favorite_border,
              size: 65,
              color: Colors.grey,
            ),
            SizedBox(height: 15),
            Text(
              'No favorites yet!',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text('Save your favourite recipes here.'),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'My Favorite Recipes',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 15),

        ...savedFavoriteRecipes.map((recipe) {
          final image = recipe['image'] ?? '';

          return Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),

              leading: image.isNotEmpty
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  image,
                  width: 65,
                  height: 65,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const SizedBox(
                      width: 65,
                      child: Center(child: Text('🍽️')),
                    );
                  },
                ),
              )
                  : const Text('🍽️', style: TextStyle(fontSize: 35)),

              title: Text(
                recipe['name'] ?? 'Unknown Recipe',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),

              subtitle: Text(recipe['category'] ?? 'Recipe'),

              trailing: IconButton(
                onPressed: () => toggleFavorite(recipe),
                icon: const Icon(
                  Icons.favorite,
                  color: Colors.red,
                ),
              ),

              onTap: () => openRecipe(recipe),
            ),
          );
        }),
      ],
    );
  }

  // Profile screen.
  Widget buildProfilePage() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.account_circle_outlined,
            size: 75,
            color: Color(0xFF287C67),
          ),
          SizedBox(height: 15),
          Text(
            'My Profile',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text('Profile features will be added later.'),
        ],
      ),
    );
  }
}

// Recipe detail screen.
class RecipeDetailScreen extends StatefulWidget {
  final Map<String, String> recipe;
  final bool isFavorite;
  final VoidCallback onFavoriteChanged;

  const RecipeDetailScreen({
    super.key,
    required this.recipe,
    required this.isFavorite,
    required this.onFavoriteChanged,
  });

  @override
  State<RecipeDetailScreen> createState() =>
      _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  late bool isFavorite;

  @override
  void initState() {
    super.initState();
    isFavorite = widget.isFavorite;
  }

  void handleFavorite() {
    setState(() {
      isFavorite = !isFavorite;
    });

    widget.onFavoriteChanged();
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final image = recipe['image'] ?? '';
    final instructions = recipe['instructions'] ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recipe Details'),
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: handleFavorite,
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite ? Colors.red : Colors.grey,
            ),
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (image.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.network(
                  image,
                  height: 210,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 190,
                      color: const Color(0xFFE4F0E9),
                      child: const Center(
                        child: Text('🍽️', style: TextStyle(fontSize: 90)),
                      ),
                    );
                  },
                ),
              )
            else
              Container(
                height: 190,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFE4F0E9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Center(
                  child: Text('🍽️', style: TextStyle(fontSize: 90)),
                ),
              ),

            const SizedBox(height: 25),

            Text(
              recipe['name'] ?? 'Recipe',
              style: const TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                const Icon(
                  Icons.restaurant,
                  color: Color(0xFF287C67),
                ),
                const SizedBox(width: 8),
                Text(
                  recipe['category'] ?? 'Recipe',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 16,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 25),

            const Text(
              'About this recipe',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              instructions.isNotEmpty
                  ? instructions
                  : 'No instructions are available for this recipe.',
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}
