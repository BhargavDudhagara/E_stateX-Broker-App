import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app/models/property_model.dart';
import 'package:app/services/property_service.dart';
import 'package:app/services/wishlist_service.dart';
import 'package:app/theme/app_colors.dart';
import 'package:app/utils/routes.dart';
import 'package:app/widgets/bottom_navbar.dart';
import 'package:flutter/material.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  // ==================== SEARCH CONTROLLER ====================

  final TextEditingController searchController = TextEditingController();

  // ==================== FILTER VALUES ====================

  String selectedType = "All";
  String selectedLocation = "All Locations";
  String selectedSort = "Recommended";

  RangeValues priceRange = const RangeValues(20, 150);

  // ==================== PROPERTY TYPES ====================

  final List<String> propertyTypes = const [
    "All",
    "House",
    "Apartment",
    "Villa",
    "Plot",
    "Farm",
  ];

  // ==================== FIRESTORE DATA ====================

  final PropertyService _propertyService = PropertyService();
  final WishlistService _wishlistService = WishlistService();

  List<PropertyModel> properties = [];
  Set<String> savedIds = {};
  bool isLoading = true;
  bool hasError = false;

  StreamSubscription? _propertySubscription;
  StreamSubscription? _wishlistSubscription;

  @override
  void initState() {
    super.initState();

    _propertySubscription = _propertyService.getApprovedProperties().listen(
      (data) {
        if (!mounted) return;

        setState(() {
          properties = data;
          isLoading = false;
          hasError = false;
        });
      },
      onError: (Object error) {
        debugPrint('Search properties error: $error');

        if (!mounted) return;

        setState(() {
          isLoading = false;
          hasError = true;
        });
      },
    );

    _wishlistSubscription = _wishlistService.getWishlist().listen((snapshot) {
      if (!mounted) return;

      setState(() {
        savedIds = snapshot.docs.map((doc) => doc.id).toSet();
      });
    }, onError: (Object error) => debugPrint('Search wishlist error: $error'));
  }

  // City name is the text before the first comma
  String _city(String location) => location.split(',').first.trim();

  // Locations are taken from the loaded properties
  List<String> get locations {
    final Map<String, String> cities = {};

    for (final property in properties) {
      final city = _city(property.location);
      if (city.isNotEmpty) cities.putIfAbsent(city.toLowerCase(), () => city);
    }

    if (selectedLocation != "All Locations") {
      cities.putIfAbsent(
        selectedLocation.toLowerCase(),
        () => selectedLocation,
      );
    }

    return ["All Locations", ...cities.values.toList()..sort()];
  }

  // Converts "1CR", "85 Lakh", "85,00,000" etc. to Lakh.
  // A plain number of 1,00,000 or more is treated as rupees, else as Lakh.
  double? _priceInLakh(String price) {
    final value = price.toLowerCase().replaceAll(',', '');
    final match = RegExp(r'\d+(\.\d+)?').firstMatch(value);

    if (match == null) return null;

    final amount = double.parse(match.group(0)!);

    if (value.contains('cr')) return amount * 100;
    if (value.contains('lakh') || value.contains('lac')) return amount;

    return amount >= 100000 ? amount / 100000 : amount;
  }

  Future<void> _toggleWishlist(PropertyModel property) async {
    final messenger = ScaffoldMessenger.of(context);
    String message;

    try {
      final added = await _wishlistService.toggle({
        ...property.toMap(),
        'id': property.id,
      });

      message = added
          ? 'Property added to wishlist'
          : 'Property removed from wishlist';
    } catch (e) {
      debugPrint('Wishlist error: $e');
      message = 'Could not update wishlist. Please try again.';
    }

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  // ==================== SEARCH FUNCTIONALITY ====================

  List<PropertyModel> get filteredProperties {
    final String query = searchController.text.trim().toLowerCase();

    final List<PropertyModel> result = properties.where((property) {
      final bool matchesSearch =
          query.isEmpty ||
          property.title.toLowerCase().contains(query) ||
          property.location.toLowerCase().contains(query) ||
          property.propertyType.toLowerCase().contains(query);

      final bool matchesType =
          selectedType == "All" || property.propertyType == selectedType;

      final bool matchesLocation =
          selectedLocation == "All Locations" ||
          _city(property.location).toLowerCase() ==
              selectedLocation.toLowerCase();

      // The slider ends are open: 20 means "20 or less", 150 "150 or more"
      final double? price = _priceInLakh(property.price);
      final bool anyPrice = priceRange.start == 20 && priceRange.end == 150;

      final bool matchesPrice =
          anyPrice ||
          (price != null &&
              (priceRange.start == 20 || price >= priceRange.start) &&
              (priceRange.end == 150 || price <= priceRange.end));

      return matchesSearch && matchesType && matchesLocation && matchesPrice;
    }).toList();

    // Properties without a readable price go to the end
    if (selectedSort == "Price: Low to High") {
      result.sort(
        (a, b) => (_priceInLakh(a.price) ?? double.infinity).compareTo(
          _priceInLakh(b.price) ?? double.infinity,
        ),
      );
    }

    if (selectedSort == "Price: High to Low") {
      result.sort(
        (a, b) => (_priceInLakh(b.price) ?? -1).compareTo(
          _priceInLakh(a.price) ?? -1,
        ),
      );
    }

    return result;
  }

  // ==================== DISPOSE ====================

  @override
  void dispose() {
    _propertySubscription?.cancel();
    _wishlistSubscription?.cancel();
    searchController.dispose();
    super.dispose();
  }

  // ==================== RESET FILTERS ====================

  void resetFilters() {
    setState(() {
      selectedType = "All";
      selectedLocation = "All Locations";
      priceRange = const RangeValues(20, 150);
    });
  }

  // ==================== FILTER SHEET ====================

  void showFilterSheet() {
    String tempType = selectedType;
    String tempLocation = selectedLocation;
    RangeValues tempPrice = priceRange;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          "Filter Properties",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () {
                            setSheetState(() {
                              tempType = "All";
                              tempLocation = "All Locations";
                              tempPrice = const RangeValues(20, 150);
                            });
                          },
                          child: const Text(
                            "Reset",
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      "Property Type",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: propertyTypes.map((String type) {
                        final bool isSelected = tempType == type;

                        return ChoiceChip(
                          label: Text(type),
                          selected: isSelected,
                          onSelected: (bool selected) {
                            setSheetState(() {
                              tempType = type;
                            });
                          },
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.background,
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      "Location",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: tempLocation,
                          isExpanded: true,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded),
                          items: locations.map((String location) {
                            return DropdownMenuItem<String>(
                              value: location,
                              child: Text(location),
                            );
                          }).toList(),
                          onChanged: (String? value) {
                            if (value == null) return;

                            setSheetState(() {
                              tempLocation = value;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        const Text(
                          "Price Range",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          "₹${tempPrice.start.round()}L - ₹${tempPrice.end.round()}L",
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    RangeSlider(
                      values: tempPrice,
                      min: 20,
                      max: 150,
                      divisions: 13,
                      activeColor: AppColors.primary,
                      inactiveColor: AppColors.border,
                      labels: RangeLabels(
                        "₹${tempPrice.start.round()}L",
                        "₹${tempPrice.end.round()}L",
                      ),
                      onChanged: (RangeValues value) {
                        setSheetState(() {
                          tempPrice = value;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {
                            selectedType = tempType;
                            selectedLocation = tempLocation;
                            priceRange = tempPrice;
                          });

                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          "Apply Filters",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ==================== SORT SHEET ====================

  void showSortSheet() {
    const List<String> options = [
      "Recommended",
      "Price: Low to High",
      "Price: High to Low",
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Sort Properties",
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 15),
              ...options.map((String option) {
                final bool selected = selectedSort == option;

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    option,
                    style: TextStyle(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? AppColors.primary
                          : AppColors.textPrimary,
                    ),
                  ),
                  trailing: selected
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.primary,
                        )
                      : null,
                  onTap: () {
                    setState(() {
                      selectedSort = option;
                    });

                    Navigator.pop(context);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // ==================== RESULTS ====================

    final List<PropertyModel> results = filteredProperties;

    // ==================== FILTER STATUS ====================

    final bool hasFilter =
        selectedType != "All" ||
        selectedLocation != "All Locations" ||
        priceRange.start != 20 ||
        priceRange.end != 150;

    return Scaffold(
      backgroundColor: AppColors.background,

      // ==================== APP BAR ====================
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "Find Your Property",
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 21,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          // ==================== CALCULATOR BUTTON ====================
          IconButton(
            onPressed: () {
              Navigator.pushNamed(context, MyRoutes.calculatorRoute);
            },
            icon: const Icon(
              Icons.calculate_outlined,
              color: AppColors.textPrimary,
            ),
          ),

          // ==================== NOTIFICATION BUTTON ====================
          IconButton(
            onPressed: () {
              // Notification functionality can be added later.
            },
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(width: 6),
        ],
      ),

      // ==================== BODY ====================
      body: Column(
        children: [
          // ==================== SEARCH BAR ====================
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: TextField(
                      controller: searchController,
                      onChanged: (String value) {
                        setState(() {});
                      },
                      decoration: const InputDecoration(
                        hintText: "Search property or location",
                        hintStyle: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: AppColors.primary,
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                // ==================== FILTER BUTTON ====================
                Container(
                  height: 52,
                  width: 52,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: IconButton(
                    onPressed: showFilterSheet,
                    icon: const Icon(Icons.tune_rounded, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),

          // ==================== PROPERTY COUNT + SORT ====================
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
            child: Row(
              children: [
                Text(
                  "${results.length} Properties Found",
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),

                const Spacer(),

                InkWell(
                  onTap: showSortSheet,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 5, vertical: 5),
                    child: Row(
                      children: [
                        Icon(
                          Icons.swap_vert_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 3),
                        Text(
                          "Sort",
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ==================== FILTER TAGS ====================
          if (hasFilter)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Row(
                children: [
                  if (selectedType != "All")
                    _filterTag(selectedType, () {
                      setState(() {
                        selectedType = "All";
                      });
                    }),
                  if (selectedLocation != "All Locations")
                    _filterTag(selectedLocation, () {
                      setState(() {
                        selectedLocation = "All Locations";
                      });
                    }),
                  if (priceRange.start != 20 || priceRange.end != 150)
                    _filterTag(
                      "₹${priceRange.start.round()}L - ₹${priceRange.end.round()}L",
                      () {
                        setState(() {
                          priceRange = const RangeValues(20, 150);
                        });
                      },
                    ),
                  const Spacer(),
                  GestureDetector(
                    onTap: resetFilters,
                    child: const Text(
                      "Clear All",
                      style: TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // ==================== PROPERTY GRID ====================
          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : hasError || results.isEmpty
                ? Center(
                    child: Text(
                      hasError
                          ? "Unable to load properties"
                          : "No properties found",
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 25),
                    itemCount: results.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.68,
                        ),
                    itemBuilder: (context, index) {
                      return _propertyCard(results[index]);
                    },
                  ),
          ),
        ],
      ),

      // ==================== BOTTOM NAVBAR ====================
      bottomNavigationBar: const BottomNavbar(),
    );
  }

  // ==================== FILTER TAG ====================

  Widget _filterTag(String text, VoidCallback onRemove) {
    return Container(
      margin: const EdgeInsets.only(right: 7),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 3),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(
              Icons.close_rounded,
              size: 14,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  // ==================== PROPERTY CARD ====================

  Widget _propertyImage(String image) {
    Widget placeholder() => Container(
      color: AppColors.background,
      child: const Center(
        child: Icon(Icons.home_outlined, color: AppColors.primary, size: 35),
      ),
    );

    if (image.isEmpty) return placeholder();

    ImageProvider provider;

    try {
      if (image.startsWith('http')) {
        provider = NetworkImage(image);
      } else if (image.startsWith('data:image')) {
        provider = MemoryImage(base64Decode(image.split(',').last));
      } else if (File(image).existsSync()) {
        provider = FileImage(File(image));
      } else {
        provider = AssetImage(image);
      }
    } catch (_) {
      return placeholder();
    }

    return Image(
      image: provider,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => placeholder(),
    );
  }

  Widget _propertyCard(PropertyModel property) {
    final bool saved = savedIds.contains(property.id);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(17),
                  ),
                  child: _propertyImage(property.image),
                ),

                // ==================== FAVORITE ICON ====================
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () => _toggleWishlist(property),
                    child: Container(
                      height: 32,
                      width: 32,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        saved
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 18,
                        color: saved ? AppColors.error : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),

                // ==================== PROPERTY TYPE ====================
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      property.propertyType,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ==================== PROPERTY DETAILS ====================
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  property.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),

                const SizedBox(height: 6),

                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        property.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                Text(
                  property.price,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
