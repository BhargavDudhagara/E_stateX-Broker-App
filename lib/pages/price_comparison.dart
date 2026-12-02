import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';

import 'package:app/theme/app_colors.dart';
import 'package:app/widgets/bottom_navbar.dart';
import 'package:app/models/property_model.dart';
import 'package:app/services/property_service.dart';

class PriceComparisonPage extends StatefulWidget {
  const PriceComparisonPage({super.key});

  @override
  State<PriceComparisonPage> createState() => _PriceComparisonPageState();
}

class _PriceComparisonPageState extends State<PriceComparisonPage> {
  final List<PropertyModel?> selectedProperties = List.filled(3, null);

  final PropertyService _propertyService = PropertyService();

  late final Stream<List<PropertyModel>> propertiesStream = _propertyService
      .getApprovedProperties();

  void removeProperty(int index) {
    setState(() {
      selectedProperties[index] = null;
    });
  }

  void selectProperty(int index, PropertyModel property) {
    setState(() {
      selectedProperties[index] = property;
    });
    Navigator.pop(context);
  }

  void showPropertySelector(int index, List<PropertyModel> properties) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.75,
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  height: 4,
                  width: 40,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Select Property',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: properties.isEmpty
                      ? const Center(
                          child: Text('No approved properties found'),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: properties.length,
                          itemBuilder: (context, i) {
                            final property = properties[i];

                            final alreadySelected = selectedProperties.any(
                              (item) => item?.id == property.id,
                            );

                            return Opacity(
                              opacity: alreadySelected ? 0.45 : 1,
                              child: InkWell(
                                onTap: alreadySelected
                                    ? null
                                    : () => selectProperty(index, property),
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Row(
                                    children: [
                                      _propertyImage(
                                        property.image,
                                        width: 85,
                                        height: 75,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              property.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              property.location,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              '₹ ${property.price}',
                                              style: const TextStyle(
                                                color: AppColors.primary,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        alreadySelected
                                            ? Icons.check_circle
                                            : Icons.add_circle_outline,
                                        color: AppColors.primary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _propertyImage(
    String image, {
    double width = 110,
    double height = 90,
  }) {
    final imageValue = image.trim();

    if (imageValue.isEmpty) {
      return _imagePlaceholder(width, height);
    }

    if (imageValue.startsWith('http://') || imageValue.startsWith('https://')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          imageValue,
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _imagePlaceholder(width, height),
        ),
      );
    }

    if (imageValue.startsWith('data:image')) {
      try {
        final encodedImage = imageValue.split(',').last;
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            base64Decode(encodedImage),
            width: width,
            height: height,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => _imagePlaceholder(width, height),
          ),
        );
      } catch (_) {
        return _imagePlaceholder(width, height);
      }
    }

    if (imageValue.startsWith('/') ||
        imageValue.contains(':\\') ||
        imageValue.startsWith('file://')) {
      final filePath = imageValue.startsWith('file://')
          ? imageValue.replaceFirst('file://', '')
          : imageValue;

      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          File(filePath),
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _imagePlaceholder(width, height),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.asset(
        imageValue,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _imagePlaceholder(width, height),
      ),
    );
  }

  Widget _imagePlaceholder(double width, double height) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: width,
        height: height,
        color: AppColors.background,
        child: const Icon(
          Icons.home_outlined,
          color: AppColors.primary,
          size: 35,
        ),
      ),
    );
  }

  double _getPriceValue(String price) {
    String value = price
        .toLowerCase()
        .replaceAll(',', '')
        .replaceAll('₹', '')
        .replaceAll('rs.', '')
        .replaceAll('rs', '')
        .trim();

    final match = RegExp(r'[\d.]+').firstMatch(value);

    if (match == null) return 0;

    double amount = double.tryParse(match.group(0)!) ?? 0;

    if (value.contains('crore') || value.contains('cr')) {
      amount *= 10000000;
    } else if (value.contains('lakh') || value.contains('lac')) {
      amount *= 100000;
    } else if (value.contains('k')) {
      amount *= 1000;
    }

    return amount;
  }

  Widget _buildSelectionCard(int index, List<PropertyModel> properties) {
    final property = selectedProperties[index];

    return Container(
      width: 235,
      margin: const EdgeInsets.only(right: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: property == null
          ? InkWell(
              onTap: () => showPropertySelector(index, properties),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 220,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary,
                    style: BorderStyle.solid,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.add_circle_outline,
                      color: AppColors.primary,
                      size: 42,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Add Property ${index + 1}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Tap to select',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    _propertyImage(
                      property.image,
                      width: double.infinity,
                      height: 130,
                    ),
                    Positioned(
                      right: 6,
                      top: 6,
                      child: GestureDetector(
                        onTap: () => removeProperty(index),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 18,
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  property.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  property.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '₹ ${property.price}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => showPropertySelector(index, properties),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size(double.infinity, 36),
                    side: const BorderSide(color: AppColors.primary),
                  ),
                  child: const Text('Change Property'),
                ),
              ],
            ),
    );
  }

  Widget _comparisonRow(String label, String Function(PropertyModel) getValue) {
    final selected = selectedProperties.whereType<PropertyModel>().toList();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          ...selected.map(
            (property) => Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Text(
                  getValue(property).isEmpty ? 'N/A' : getValue(property),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComparison() {
    final selected = selectedProperties.whereType<PropertyModel>().toList();

    if (selected.length < 2) return const SizedBox.shrink();

    final prices = selected
        .map((property) => _getPriceValue(property.price))
        .toList();

    final validPrices = prices.where((price) => price > 0).toList();

    String lowestPrice = 'N/A';
    String highestPrice = 'N/A';
    String difference = 'N/A';

    if (validPrices.isNotEmpty) {
      lowestPrice =
          '₹ ${validPrices.reduce((a, b) => a < b ? a : b).toStringAsFixed(0)}';
      highestPrice =
          '₹ ${validPrices.reduce((a, b) => a > b ? a : b).toStringAsFixed(0)}';
      difference =
          '₹ ${(validPrices.reduce((a, b) => a > b ? a : b) - validPrices.reduce((a, b) => a < b ? a : b)).toStringAsFixed(0)}';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 28),
        const Text(
          'Property Comparison',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              _comparisonRow('Property Name', (p) => p.title),
              _comparisonRow('Price', (p) => '₹ ${p.price}'),
              _comparisonRow('Property Type', (p) => p.propertyType),
              _comparisonRow('Listing Type', (p) => p.listingType),
              _comparisonRow('Location', (p) => p.location),
              _comparisonRow('Area', (p) => p.area),
              _comparisonRow('Bedrooms', (p) => p.bedrooms),
              _comparisonRow('Bathrooms', (p) => p.bathrooms),
              _comparisonRow('Floors', (p) => p.floors),
              _comparisonRow('Parking', (p) => p.parking),
              _comparisonRow('Furnishing', (p) => p.furnishing),
              _comparisonRow('Year', (p) => p.year),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Price Summary',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _summaryCard(
                'Lowest Price',
                lowestPrice,
                Icons.trending_down,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _summaryCard(
                'Highest Price',
                highestPrice,
                Icons.trending_up,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _summaryCard('Price Difference', difference, Icons.compare_arrows),
      ],
    );
  }

  Widget _summaryCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Price Comparison',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        backgroundColor: AppColors.surface,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      bottomNavigationBar: const BottomNavbar(),
      body: StreamBuilder<List<PropertyModel>>(
        stream: propertiesStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final errorMessage = snapshot.error.toString();
            debugPrint('PriceComparisonPage properties error: $errorMessage');

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 42,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Unable to load properties',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      errorMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final properties = snapshot.data ?? <PropertyModel>[];

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Compare Your Dream Properties',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Select up to 3 properties and compare their prices, areas and features.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Select Properties',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Choose at least 2 properties to compare.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                // No fixed height: cards size themselves to their content,
                // so they do not overflow with larger fonts.
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: List.generate(
                        3,
                        (index) => _buildSelectionCard(index, properties),
                      ),
                    ),
                  ),
                ),
                _buildComparison(),
                const SizedBox(height: 25),
              ],
            ),
          );
        },
      ),
    );
  }
}
