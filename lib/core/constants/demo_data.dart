import '../../models/category_model.dart';
import '../../models/food_model.dart';
import '../../models/restaurant_model.dart';
import '../../models/review_model.dart';

/// Sample categories and restaurants used when running in local demo mode
/// (or while Firestore collections are still empty).
///
/// Leaving `imageUrl` empty lets our widgets display crisp styled icon headers
/// with zero network dependency. When Firestore supplies image URLs, the same
/// widgets load them automatically via `Image.network`.
class DemoData {
  DemoData._();

  static const List<CategoryModel> categories = [
    CategoryModel(
      categoryId: 'cat_breakfast',
      categoryName: 'Breakfast',
      iconName: 'breakfast',
    ),
    CategoryModel(
      categoryId: 'cat_lunch',
      categoryName: 'Lunch',
      iconName: 'lunch',
    ),
    CategoryModel(
      categoryId: 'cat_dinner',
      categoryName: 'Dinner',
      iconName: 'dinner',
    ),
    CategoryModel(
      categoryId: 'cat_fast_food',
      categoryName: 'Fast Food',
      iconName: 'fast_food',
    ),
    CategoryModel(
      categoryId: 'cat_pizza',
      categoryName: 'Pizza',
      iconName: 'pizza',
    ),
    CategoryModel(
      categoryId: 'cat_burger',
      categoryName: 'Burger',
      iconName: 'burger',
    ),
    CategoryModel(
      categoryId: 'cat_traditional',
      categoryName: 'Traditional Food',
      iconName: 'traditional',
    ),
    CategoryModel(
      categoryId: 'cat_drinks',
      categoryName: 'Drinks',
      iconName: 'drinks',
    ),
    CategoryModel(
      categoryId: 'cat_desserts',
      categoryName: 'Desserts',
      iconName: 'desserts',
    ),
  ];

  static const List<RestaurantModel> restaurants = [
    RestaurantModel(
      restaurantId: 'rest_habesha_kitchen',
      restaurantName: 'Habesha Spice Kitchen',
      description:
          'Authentic traditional dishes cooked with fresh herbs, slow-simmered '
          'stews, and warm handmade flatbread served family-style.',
      location: 'Bole, Addis Ababa',
      categories: ['Traditional Food', 'Lunch', 'Dinner'],
      rating: 4.9,
      reviewCount: 312,
      deliveryFee: 1.50,
      estimatedDeliveryTime: '25–35 min',
      isOpen: true,
      isPopular: true,
    ),
    RestaurantModel(
      restaurantId: 'rest_roma_woodfire',
      restaurantName: 'Roma Woodfire Pizza',
      description:
          'Thin-crust artisan pizzas baked in a stone oven with crushed '
          'tomatoes, creamy mozzarella, and fresh basil.',
      location: 'Kazanchis, Addis Ababa',
      categories: ['Pizza', 'Dinner', 'Fast Food'],
      rating: 4.8,
      reviewCount: 245,
      deliveryFee: 2.00,
      estimatedDeliveryTime: '20–30 min',
      isOpen: true,
      isPopular: true,
    ),
    RestaurantModel(
      restaurantId: 'rest_smash_burger',
      restaurantName: 'Urban Smash Burger',
      description:
          'Crispy-edged beef and chicken burgers, seasoned golden fries, and '
          'house-made creamy milkshakes ready fast.',
      location: 'Sarbet, Addis Ababa',
      categories: ['Burger', 'Fast Food', 'Lunch'],
      rating: 4.7,
      reviewCount: 198,
      deliveryFee: 0.00,
      estimatedDeliveryTime: '15–25 min',
      isOpen: true,
      isPopular: true,
    ),
    RestaurantModel(
      restaurantId: 'rest_sunrise_cafe',
      restaurantName: 'Sunrise Roastery & Bakery',
      description:
          'Freshly roasted coffee, warm croissants, hearty breakfast plates, '
          'and cold-pressed juices to start your morning right.',
      location: 'Old Airport, Addis Ababa',
      categories: ['Breakfast', 'Drinks', 'Desserts'],
      rating: 4.8,
      reviewCount: 164,
      deliveryFee: 1.00,
      estimatedDeliveryTime: '15–20 min',
      isOpen: true,
      isPopular: false,
    ),
    RestaurantModel(
      restaurantId: 'rest_green_bowl',
      restaurantName: 'Green Bowl Eatery',
      description:
          'Balanced rice bowls, grilled wraps, crisp salads, and refreshing '
          'smoothies crafted for everyday lunch and dinner.',
      location: 'CMC, Addis Ababa',
      categories: ['Lunch', 'Dinner', 'Drinks'],
      rating: 4.5,
      reviewCount: 118,
      deliveryFee: 2.50,
      estimatedDeliveryTime: '30–40 min',
      isOpen: true,
      isPopular: false,
    ),
    RestaurantModel(
      restaurantId: 'rest_sweet_tooth',
      restaurantName: 'Velvet Crumb Desserts',
      description:
          'Handcrafted cakes, warm waffles, gelato scoops, and specialty iced '
          'lattes made fresh throughout the day.',
      location: 'Piassa, Addis Ababa',
      categories: ['Desserts', 'Drinks', 'Breakfast'],
      rating: 4.6,
      reviewCount: 142,
      deliveryFee: 1.75,
      estimatedDeliveryTime: '20–30 min',
      isOpen: false,
      isPopular: true,
    ),
    RestaurantModel(
      restaurantId: 'rest_corner_grill',
      restaurantName: 'Corner Flame Grill',
      description:
          'Char-grilled platters, spicy wings, loaded wraps, and classic side '
          'dishes packed hot for delivery.',
      location: 'Megenagna, Addis Ababa',
      categories: ['Fast Food', 'Burger', 'Dinner'],
      rating: 4.3,
      reviewCount: 94,
      deliveryFee: 1.25,
      estimatedDeliveryTime: '25–35 min',
      isOpen: true,
      isPopular: false,
    ),
    RestaurantModel(
      restaurantId: 'rest_teff_table',
      restaurantName: 'Golden Teff Table',
      description:
          'Regional breakfast classics, spiced teas, and wholesome lunch '
          'platters inspired by home kitchens.',
      location: 'Gerji, Addis Ababa',
      categories: ['Traditional Food', 'Breakfast', 'Lunch'],
      rating: 4.4,
      reviewCount: 87,
      deliveryFee: 0.00,
      estimatedDeliveryTime: '25–40 min',
      isOpen: false,
      isPopular: false,
    ),
  ];

  static const List<String> suggestedLocations = [
    'Bole, Addis Ababa',
    'Kazanchis, Addis Ababa',
    'Sarbet, Addis Ababa',
    'Old Airport, Addis Ababa',
    'CMC, Addis Ababa',
    'Piassa, Addis Ababa',
  ];

  static const List<FoodModel> foods = [
    // Traditional Food
    FoodModel(
      foodId: 'food_doro_wat',
      restaurantId: 'rest_habesha_kitchen',
      categoryId: 'cat_traditional',
      foodName: 'Special Doro Wat',
      description:
          'Slow-simmered spicy chicken stew with caramelized onions, berbere '
          'spices, and a boiled egg, served with warm teff injera.',
      price: 14.50,
      rating: 4.9,
      isAvailable: true,
      isRecommended: true,
    ),
    FoodModel(
      foodId: 'food_beyaynetu',
      restaurantId: 'rest_habesha_kitchen',
      categoryId: 'cat_traditional',
      foodName: 'Veggie Beyaynetu Platter',
      description:
          'Colorful assortment of spiced lentils, split peas, collard greens, '
          'beetroot, and cabbage served over soft injera.',
      price: 10.00,
      rating: 4.8,
      isAvailable: true,
      isRecommended: true,
    ),
    FoodModel(
      foodId: 'food_kitfo',
      restaurantId: 'rest_habesha_kitchen',
      categoryId: 'cat_dinner',
      foodName: 'House Kitfo Combo',
      description:
          'Seasoned minced beef gently tossed in spiced butter and mitmita, '
          'paired with fresh cottage cheese and greens.',
      price: 16.00,
      rating: 4.9,
      isAvailable: false,
      isRecommended: false,
    ),

    // Pizza
    FoodModel(
      foodId: 'food_margherita',
      restaurantId: 'rest_roma_woodfire',
      categoryId: 'cat_pizza',
      foodName: 'Margherita Woodfire Pizza',
      description:
          'Classic thin-crust pizza topped with San Marzano tomato sauce, '
          'fresh mozzarella, extra-virgin olive oil, and basil leaves.',
      price: 12.50,
      rating: 4.8,
      isAvailable: true,
      isRecommended: true,
    ),
    FoodModel(
      foodId: 'food_pepperoni',
      restaurantId: 'rest_roma_woodfire',
      categoryId: 'cat_pizza',
      foodName: 'Crispy Pepperoni Feast',
      description:
          'Stone-baked crust loaded with rich tomato sauce, melted cheese, '
          'crispy beef pepperoni, and a touch of oregano.',
      price: 15.00,
      rating: 4.9,
      isAvailable: true,
      isRecommended: true,
    ),
    FoodModel(
      foodId: 'food_garlic_bread',
      restaurantId: 'rest_roma_woodfire',
      categoryId: 'cat_fast_food',
      foodName: 'Cheesy Garlic Flatbread',
      description:
          'Oven-warmed dough brushed with roasted garlic butter, parsley, '
          'and bubbling mozzarella served with marinara dip.',
      price: 6.50,
      rating: 4.6,
      isAvailable: true,
      isRecommended: false,
    ),

    // Burger & Fast Food
    FoodModel(
      foodId: 'food_double_smash',
      restaurantId: 'rest_smash_burger',
      categoryId: 'cat_burger',
      foodName: 'Double Smash Cheese Burger',
      description:
          'Two seared beef patties with melted cheddar, caramelized onions, '
          'crunchy pickles, and smoky house sauce on a toasted brioche bun.',
      price: 11.75,
      rating: 4.8,
      isAvailable: true,
      isRecommended: true,
    ),
    FoodModel(
      foodId: 'food_crispy_chicken_burger',
      restaurantId: 'rest_smash_burger',
      categoryId: 'cat_burger',
      foodName: 'Crispy Chicken Crunch Burger',
      description:
          'Golden fried chicken fillet layered with tangy slaw, lettuce, '
          'and spicy mayo inside a soft sesame bun.',
      price: 10.25,
      rating: 4.7,
      isAvailable: true,
      isRecommended: false,
    ),
    FoodModel(
      foodId: 'food_loaded_fries',
      restaurantId: 'rest_corner_grill',
      categoryId: 'cat_fast_food',
      foodName: 'Loaded Grill Fries',
      description:
          'Crispy seasoned fries topped with grilled chicken strips, melted '
          'cheese sauce, jalapenos, and fresh herbs.',
      price: 7.50,
      rating: 4.5,
      isAvailable: true,
      isRecommended: false,
    ),
    FoodModel(
      foodId: 'food_flame_wings',
      restaurantId: 'rest_corner_grill',
      categoryId: 'cat_dinner',
      foodName: 'Smoky Flame Wings (8 pcs)',
      description:
          'Char-grilled chicken wings glazed in honey-chili BBQ sauce with '
          'cool ranch dipping sauce.',
      price: 9.90,
      rating: 4.4,
      isAvailable: true,
      isRecommended: false,
    ),

    // Breakfast
    FoodModel(
      foodId: 'food_avocado_toast',
      restaurantId: 'rest_sunrise_cafe',
      categoryId: 'cat_breakfast',
      foodName: 'Avocado & Egg Sourdough',
      description:
          'Creamy smashed avocado, two poached eggs, cherry tomatoes, and '
          'chili flakes served on toasted country sourdough.',
      price: 8.50,
      rating: 4.7,
      isAvailable: true,
      isRecommended: true,
    ),
    FoodModel(
      foodId: 'food_chechebsa',
      restaurantId: 'rest_teff_table',
      categoryId: 'cat_breakfast',
      foodName: 'Spiced Honey Chechebsa',
      description:
          'Warm torn flatbread pan-tossed with spiced butter and berbere, '
          'drizzled with wildflower honey on the side.',
      price: 7.00,
      rating: 4.6,
      isAvailable: true,
      isRecommended: false,
    ),

    // Lunch
    FoodModel(
      foodId: 'food_harvest_bowl',
      restaurantId: 'rest_green_bowl',
      categoryId: 'cat_lunch',
      foodName: 'Grilled Chicken Rice Bowl',
      description:
          'Herb-grilled chicken over fragrant rice with roasted sweet potato, '
          'fresh greens, avocado, and citrus tahini dressing.',
      price: 11.25,
      rating: 4.6,
      isAvailable: true,
      isRecommended: false,
    ),
    FoodModel(
      foodId: 'food_veggie_wrap',
      restaurantId: 'rest_green_bowl',
      categoryId: 'cat_lunch',
      foodName: 'Mediterranean Falafel Wrap',
      description:
          'Crispy herb falafel wrapped with hummus, crunchy cucumbers, '
          'tomatoes, pickled onions, and garlic yogurt sauce.',
      price: 8.90,
      rating: 4.5,
      isAvailable: true,
      isRecommended: false,
    ),

    // Drinks
    FoodModel(
      foodId: 'food_iced_latte',
      restaurantId: 'rest_sunrise_cafe',
      categoryId: 'cat_drinks',
      foodName: 'Iced Caramel Macchiato',
      description:
          'Single-origin espresso poured over chilled milk, ice, and a light '
          'swirl of buttery caramel syrup.',
      price: 4.75,
      rating: 4.8,
      isAvailable: true,
      isRecommended: false,
    ),
    FoodModel(
      foodId: 'food_mango_smoothie',
      restaurantId: 'rest_green_bowl',
      categoryId: 'cat_drinks',
      foodName: 'Fresh Mango Passion Smoothie',
      description:
          'Ripe mango, passion fruit, and a squeeze of lime blended thick '
          'with zero added sugar.',
      price: 5.25,
      rating: 4.7,
      isAvailable: true,
      isRecommended: false,
    ),

    // Desserts
    FoodModel(
      foodId: 'food_belgian_waffle',
      restaurantId: 'rest_sweet_tooth',
      categoryId: 'cat_desserts',
      foodName: 'Berry Chocolate Waffle',
      description:
          'Crisp golden Belgian waffle finished with dark chocolate drizzle, '
          'fresh berries, and a scoop of vanilla gelato.',
      price: 7.90,
      rating: 4.8,
      isAvailable: true,
      isRecommended: true,
    ),
    FoodModel(
      foodId: 'food_tiramisu',
      restaurantId: 'rest_sweet_tooth',
      categoryId: 'cat_desserts',
      foodName: 'Classic Espresso Tiramisu',
      description:
          'Layers of espresso-soaked sponge and velvety mascarpone cream '
          'dusted with rich unsweetened cocoa.',
      price: 6.75,
      rating: 4.7,
      isAvailable: false,
      isRecommended: false,
    ),
  ];

  /// Initial sample reviews from other customers for demo mode.
  static List<ReviewModel> get sampleReviews => [
        ReviewModel(
          reviewId: 'rev_demo_1',
          customerId: 'demo_cust_selam',
          customerName: 'Selam Tadesse',
          restaurantId: 'rest_habesha_kitchen',
          orderId: 'ORD-DEMO-1001',
          rating: 5,
          comment:
              'Warm, flavorful, and arrived right on time. The spice balance is amazing!',
          createdAt: DateTime(2026, 12, 20, 19, 30),
        ),
        ReviewModel(
          reviewId: 'rev_demo_2',
          customerId: 'demo_cust_dawit',
          customerName: 'Dawit Kebede',
          restaurantId: 'rest_habesha_kitchen',
          foodId: 'food_doro_wat',
          orderId: 'ORD-DEMO-1002',
          rating: 5,
          comment:
              'Best Doro Wat in the neighborhood — rich sauce and generous portion.',
          createdAt: DateTime(2026, 12, 22, 13, 15),
        ),
        ReviewModel(
          reviewId: 'rev_demo_3',
          customerId: 'demo_cust_hana',
          customerName: 'Hana Girma',
          restaurantId: 'rest_roma_woodfire',
          orderId: 'ORD-DEMO-1003',
          rating: 5,
          comment:
              'Crispy thin crust and super fast delivery. Still hot when it arrived.',
          createdAt: DateTime(2026, 12, 24, 20, 10),
        ),
        ReviewModel(
          reviewId: 'rev_demo_4',
          customerId: 'demo_cust_yonas',
          customerName: 'Yonas Alemayehu',
          restaurantId: 'rest_roma_woodfire',
          foodId: 'food_margherita',
          orderId: 'ORD-DEMO-1004',
          rating: 4,
          comment:
              'Fresh basil and mozzarella tasted great. Would order again!',
          createdAt: DateTime(2026, 12, 26, 18, 45),
        ),
        ReviewModel(
          reviewId: 'rev_demo_5',
          customerId: 'demo_cust_meron',
          customerName: 'Meron Assefa',
          restaurantId: 'rest_smash_burger',
          orderId: 'ORD-DEMO-1005',
          rating: 5,
          comment:
              'Juicy burgers and free delivery made this an easy favorite.',
          createdAt: DateTime(2026, 12, 27, 12, 50),
        ),
      ];
}
