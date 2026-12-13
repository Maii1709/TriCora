
import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../core/theme/tricora_theme.dart';
import '../services/fare_service.dart';

class FareManagementPage extends StatefulWidget {
  const FareManagementPage({super.key});

  @override
  State<FareManagementPage> createState() => _FareManagementPageState();
}

class _FareManagementPageState extends State<FareManagementPage> {
  final FareService _fareService = FareService();

  final Set<String> _processingIds = {};

  bool _showInactive = true;

  Future<void> _showFareDialog({
    String? fareId,
    Map<String, dynamic>? fareData,
  }) async {
    final isEditing = fareId != null;

    final originController = TextEditingController(
      text: (fareData?['origin'] ?? '').toString(),
    );

    final destinationController = TextEditingController(
      text: (fareData?['destination'] ?? '').toString(),
    );

    final minimumController = TextEditingController(
      text: fareData?['minimumFare']?.toString() ?? '',
    );

    final maximumController = TextEditingController(
      text: fareData?['maximumFare']?.toString() ?? '',
    );

    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        bool saving = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                isEditing ? 'Edit Fare Guide' : 'Add Fare Guide',
                style: const TextStyle(
                  color: TriCoraTheme.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'ROUTE LOCATIONS',
                            style: TextStyle(
                              color: TriCoraTheme.muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        _LocationSearchField(
                          controller: originController,
                          label: 'Origin',
                          hint: 'Search pickup location',
                          icon: Icons.trip_origin,
                        ),

                        const SizedBox(height: 16),

                        _LocationSearchField(
                          controller: destinationController,
                          label: 'Destination',
                          hint: 'Search destination',
                          icon: Icons.location_on_outlined,
                        ),

                        const SizedBox(height: 22),

                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'APPROVED FARE RANGE',
                            style: TextStyle(
                              color: TriCoraTheme.muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        _formField(
                          controller: minimumController,
                          label: 'Minimum Fare (₱)',
                          hint: 'e.g. 20',
                          isNumber: true,
                        ),

                        const SizedBox(height: 14),

                        _formField(
                          controller: maximumController,
                          label: 'Maximum Fare (₱)',
                          hint: 'e.g. 40',
                          isNumber: true,
                        ),

                        const SizedBox(height: 12),

                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: TriCoraTheme.navy.withAlpha(8),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 18,
                                color: TriCoraTheme.muted,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Search and select the correct locations from the suggestions. '
                                  'Passengers will see this fare range when booking the matching route.',
                                  style: TextStyle(
                                    color: TriCoraTheme.muted,
                                    fontSize: 12,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) {
                            return;
                          }

                          final minimum = double.tryParse(
                            minimumController.text.trim(),
                          );

                          final maximum = double.tryParse(
                            maximumController.text.trim(),
                          );

                          if (minimum == null || maximum == null) {
                            return;
                          }

                          if (maximum < minimum) {
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Maximum fare must be equal to or greater than minimum fare.',
                                ),
                              ),
                            );
                            return;
                          }

                          final origin = originController.text.trim();
                          final destination =
                              destinationController.text.trim();

                          if (origin.toLowerCase() ==
                              destination.toLowerCase()) {
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Origin and destination must be different.',
                                ),
                              ),
                            );
                            return;
                          }

                          setDialogState(() => saving = true);

                          try {
                            if (isEditing) {
                              await _fareService.updateFareGuide(
                                fareId: fareId,
                                origin: origin,
                                destination: destination,
                                minimumFare: minimum,
                                maximumFare: maximum,
                              );
                            } else {
                              await _fareService.addFareGuide(
                                origin: origin,
                                destination: destination,
                                minimumFare: minimum,
                                maximumFare: maximum,
                              );
                            }

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } catch (error) {
                            if (dialogContext.mounted) {
                              setDialogState(() => saving = false);
                            }

                            if (dialogContext.mounted) {
                              ScaffoldMessenger.of(dialogContext)
                                  .showSnackBar(
                                SnackBar(
                                  content: Text(
                                    error.toString().replaceFirst(
                                          'Exception: ',
                                          '',
                                        ),
                                  ),
                                ),
                              );
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TriCoraTheme.red,
                    foregroundColor: Colors.white,
                  ),
                  child: saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(isEditing ? 'Save Changes' : 'Add Fare'),
                ),
              ],
            );
          },
        );
      },
    );

    // showDialog completes as soon as Navigator.pop is called, while the
    // dialog route may still be running its reverse transition. Keep the
    // controllers alive until that transition has finished so the TextFormField
    // widgets are not still attached to controllers that have been disposed.
    await Future<void>.delayed(const Duration(milliseconds: 300));

    originController.dispose();
    destinationController.dispose();
    minimumController.dispose();
    maximumController.dispose();

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditing
                ? 'Fare guide updated successfully.'
                : 'Fare guide added successfully.',
          ),
          backgroundColor: Colors.green.shade700,
        ),
      );
    }
  }

  Widget _formField({
    required TextEditingController controller,
    required String label,
    required String hint,
    bool isNumber = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: isNumber
            ? const Icon(Icons.payments_outlined)
            : const Icon(Icons.location_on_outlined),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      validator: (value) {
        final text = value?.trim() ?? '';

        if (text.isEmpty) {
          return 'This field is required.';
        }

        if (isNumber) {
          final amount = double.tryParse(text);

          if (amount == null || amount <= 0) {
            return 'Enter a valid amount greater than zero.';
          }
        }

        return null;
      },
    );
  }

  Future<void> _changeFareStatus({
    required String fareId,
    required bool newStatus,
  }) async {
    if (_processingIds.contains(fareId)) return;

    setState(() => _processingIds.add(fareId));

    try {
      await _fareService.setFareGuideStatus(
        fareId: fareId,
        isActive: newStatus,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus
                ? 'Fare guide activated.'
                : 'Fare guide deactivated.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to update fare guide: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _processingIds.remove(fareId));
      }
    }
  }

  Future<void> _deleteFareGuide({
    required String fareId,
    required String route,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Fare Guide?'),
        content: Text(
          'Are you sure you want to permanently delete $route?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: TriCoraTheme.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _fareService.deleteFareGuide(fareId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fare guide deleted.')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to delete fare guide: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Fare Management',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showFareDialog(),
        backgroundColor: TriCoraTheme.red,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Fare Guide'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Manage Fare Guides',
                  style: TextStyle(
                    color: TriCoraTheme.navy,
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Set and maintain suggested fare ranges for tricycle routes in Bongao.',
                  style: TextStyle(
                    color: TriCoraTheme.muted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 22),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Show inactive fare guides',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Include deactivated routes in this list.',
                  ),
                  value: _showInactive,
                  activeThumbColor: TriCoraTheme.red,
                  onChanged: (value) {
                    setState(() => _showInactive = value);
                  },
                ),
                const SizedBox(height: 12),
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _fareService.getFareGuides(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _messageCard(
                        'Unable to load fare guides: ${snapshot.error}',
                        Icons.error_outline,
                      );
                    }

                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(35),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: TriCoraTheme.red,
                          ),
                        ),
                      );
                    }

                    final fares = (snapshot.data?.docs ?? []).where((doc) {
                      final isActive = doc.data()['isActive'] == true;
                      return _showInactive || isActive;
                    }).toList();

                    if (fares.isEmpty) {
                      return _messageCard(
                        'No fare guides found. Add your first route using the button below.',
                        Icons.route_outlined,
                      );
                    }

                    return Column(
                      children: fares.map((doc) {
                        return _fareCard(
                          fareId: doc.id,
                          data: doc.data(),
                        );
                      }).toList(),
                    );
                  },
                ),
                const SizedBox(height: 90),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fareCard({
    required String fareId,
    required Map<String, dynamic> data,
  }) {
    final origin = (data['origin'] ?? '').toString();
    final destination = (data['destination'] ?? '').toString();
    final minimum = (data['minimumFare'] as num?)?.toDouble() ?? 0;
    final maximum = (data['maximumFare'] as num?)?.toDouble() ?? 0;
    final isActive = data['isActive'] == true;
    final isProcessing = _processingIds.contains(fareId);

    final route = '$origin to $destination';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: TriCoraTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.route_outlined,
                color: TriCoraTheme.red,
                size: 23,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  route,
                  style: const TextStyle(
                    color: TriCoraTheme.navy,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              _statusBadge(
                isActive ? 'ACTIVE' : 'INACTIVE',
                isActive ? Colors.green : Colors.grey,
              ),
            ],
          ),
          const SizedBox(height: 17),
          const Text(
            'Suggested Fare Range',
            style: TextStyle(
              color: TriCoraTheme.muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '₱${minimum.toStringAsFixed(2)} – ₱${maximum.toStringAsFixed(2)}',
            style: const TextStyle(
              color: TriCoraTheme.navy,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const Divider(height: 25),
          if (isProcessing)
            const Center(
              child: CircularProgressIndicator(
                color: TriCoraTheme.red,
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _showFareDialog(
                    fareId: fareId,
                    fareData: data,
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _changeFareStatus(
                    fareId: fareId,
                    newStatus: !isActive,
                  ),
                  icon: Icon(
                    isActive
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 18,
                  ),
                  label: Text(isActive ? 'Deactivate' : 'Activate'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _deleteFareGuide(
                    fareId: fareId,
                    route: route,
                  ),
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 18,
                  ),
                  label: const Text('Delete'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: TriCoraTheme.red,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _statusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withAlpha(22),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _messageCard(String message, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TriCoraTheme.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: TriCoraTheme.muted, size: 36),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: TriCoraTheme.muted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// OPENSTREETMAP LOCATION SEARCH FIELD
// No map is displayed on the terminal side.
// ============================================================

class _LocationSearchField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;

  const _LocationSearchField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
  });

  @override
  State<_LocationSearchField> createState() =>
      _LocationSearchFieldState();
}

class _LocationSearchFieldState extends State<_LocationSearchField> {
  Timer? _debounce;

  List<_LocationSuggestion> _suggestions = [];

  bool _isSearching = false;
  bool _hasSearchError = false;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();

    if (value.trim().length < 3) {
      setState(() {
        _suggestions = [];
        _isSearching = false;
        _hasSearchError = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _hasSearchError = false;
    });

    _debounce = Timer(
      const Duration(milliseconds: 500),
      () => _searchLocations(value.trim()),
    );
  }

  Future<void> _searchLocations(String query) async {
    try {
      final uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/search',
        {
          'q': query,
          'format': 'jsonv2',
          'limit': '6',
          'addressdetails': '1',
          'countrycodes': 'ph',
        },
      );

      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Accept-Language': 'en',
          'User-Agent': 'TriCoraPassengerApp/1.0',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Location search failed.');
      }

      final List<dynamic> results = jsonDecode(response.body);

      final locations = results
          .map(
            (item) => _LocationSuggestion.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .where((location) => location.name.isNotEmpty)
          .toList();

      if (!mounted) return;

      setState(() {
        _suggestions = locations;
        _isSearching = false;
        _hasSearchError = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _suggestions = [];
        _isSearching = false;
        _hasSearchError = true;
      });
    }
  }

  void _selectLocation(_LocationSuggestion suggestion) {
    widget.controller.text = suggestion.name;

    setState(() {
      _suggestions = [];
      _isSearching = false;
      _hasSearchError = false;
    });

    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: widget.controller,
          onChanged: _onSearchChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            prefixIcon: Icon(widget.icon),
            suffixIcon: _isSearching
                ? const Padding(
                    padding: EdgeInsets.all(13),
                    child: SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    ),
                  )
                : widget.controller.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear location',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          widget.controller.clear();
                          setState(() {
                            _suggestions = [];
                            _hasSearchError = false;
                          });
                        },
                      )
                    : const Icon(Icons.search),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter a location.';
            }

            return null;
          },
        ),

        if (_suggestions.isNotEmpty) ...[
          const SizedBox(height: 5),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: TriCoraTheme.border),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _suggestions.length,
              separatorBuilder: (_, __) => const Divider(
                height: 1,
                indent: 48,
              ),
              itemBuilder: (context, index) {
                final suggestion = _suggestions[index];

                return ListTile(
                  dense: true,
                  leading: const Icon(
                    Icons.location_on_outlined,
                    color: TriCoraTheme.red,
                  ),
                  title: Text(
                    suggestion.name,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => _selectLocation(suggestion),
                );
              },
            ),
          ),
        ],

        if (_hasSearchError) ...[
          const SizedBox(height: 6),
          const Text(
            'Unable to search locations right now. Please try again.',
            style: TextStyle(
              color: Colors.red,
              fontSize: 11,
            ),
          ),
        ],

        if (!_isSearching &&
            _suggestions.isEmpty &&
            widget.controller.text.trim().length >= 3 &&
            !_hasSearchError)
          const SizedBox(height: 4),
      ],
    );
  }
}

class _LocationSuggestion {
  final String name;

  const _LocationSuggestion({
    required this.name,
  });

  factory _LocationSuggestion.fromJson(Map<String, dynamic> json) {
    return _LocationSuggestion(
      name: (json['display_name'] ?? '').toString(),
    );
  }
}
