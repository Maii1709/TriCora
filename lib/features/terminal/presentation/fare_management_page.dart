
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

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
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _formField(
                        controller: originController,
                        label: 'Origin',
                        hint: 'e.g. Bongao Town Proper',
                      ),
                      const SizedBox(height: 14),
                      _formField(
                        controller: destinationController,
                        label: 'Destination',
                        hint: 'e.g. Airport',
                      ),
                      const SizedBox(height: 14),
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
                      const SizedBox(height: 10),
                      const Text(
                        'Enter the approved fare range for this route.',
                        style: TextStyle(
                          color: TriCoraTheme.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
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

                          setDialogState(() => saving = true);

                          try {
                            if (isEditing) {
                              await _fareService.updateFareGuide(
                                fareId: fareId,
                                origin: originController.text,
                                destination: destinationController.text,
                                minimumFare: minimum,
                                maximumFare: maximum,
                              );
                            } else {
                              await _fareService.addFareGuide(
                                origin: originController.text,
                                destination: destinationController.text,
                                minimumFare: minimum,
                                maximumFare: maximum,
                              );
                            }

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } catch (error) {
                            setDialogState(() => saving = false);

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
