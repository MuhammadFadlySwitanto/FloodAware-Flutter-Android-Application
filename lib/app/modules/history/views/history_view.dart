import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/history_controller.dart';

class HistoryView extends GetView<HistoryController> {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Riwayat Data',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => controller.fetchHistoricalData(),
          ),
          IconButton(
            icon: const Icon(Icons.filter_alt),
            onPressed: () => _showFilterDialog(context),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (controller.errorMessage.value.isNotEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                Text(controller.errorMessage.value),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => controller.fetchHistoricalData(),
                  child: const Text('Refresh'),
                ),
              ],
            ),
          );
        }
        
        if (controller.historicalData.isEmpty) {
          return const Center(
            child: Text('Tidak ada data historis'),
          );
        }
        
        return Column(
          children: [
            // Filter info
            _buildFilterInfo(),
            
            // Table header
            Container(
              color: Colors.grey.shade200,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              child: Row(
                children: [
                  const SizedBox(width: 40, child: Text('No')),
                  Expanded(
                    flex: 2,
                    child: InkWell(
                      onTap: () => controller.toggleSortOrder(),
                      child: Row(
                        children: [
                          const Text('Waktu'),
                          const SizedBox(width: 4),
                          Icon(
                            controller.isDescending.value
                                ? Icons.arrow_downward
                                : Icons.arrow_upward,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Expanded(child: Text('Jarak')),
                  const Expanded(child: Text('Status')),
                ],
              ),
            ),
            
            // Table body
            Expanded(
              child: ListView.builder(
                itemCount: controller.paginatedData.length,
                itemBuilder: (context, index) {
                  final data = controller.paginatedData[index];
                  final itemNumber = (controller.currentPage.value - 1) * 
                      controller.pageSize.value + index + 1;
                  
                  return Container(
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: Colors.grey.shade300,
                          width: 1,
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 16,
                    ),
                    child: Row(
                      children: [
                        // No
                        SizedBox(
                          width: 40,
                          child: Text(
                            itemNumber.toString(),
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                        
                        // Date/Time
                        Expanded(
                          flex: 2,
                          child: Text(
                            controller.getDisplayDateTime(data),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        
                        // Water Level
                        Expanded(
                          child: Text(
                            '${data.jarak.toStringAsFixed(1)} cm',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                        
                        // Status
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: controller
                                .getStatusColor(controller.determineStatus(data.jarak)) // Changed here
                                .withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              controller.determineStatus(data.jarak).toUpperCase(), // Changed here
                              style: TextStyle(
                                color: controller.getStatusColor(controller.determineStatus(data.jarak)), // Changed here
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            
            // Pagination
            _buildPagination(),
          ],
        );
      }),
    );
  }
  
  Widget _buildFilterInfo() {
    return Obx(() {
      bool hasFilters = controller.startDate.value != null || 
                       controller.endDate.value != null;
                       
      if (!hasFilters) return const SizedBox.shrink();
      
      return Container(
        color: Colors.blue.shade50,
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            const Icon(Icons.filter_list, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Filter: ' +
                (controller.startDate.value != null
                    ? 'Dari ${DateFormat('dd/MM/yyyy').format(controller.startDate.value!)}'
                    : '') +
                (controller.endDate.value != null
                    ? ' - Sampai ${DateFormat('dd/MM/yyyy').format(controller.endDate.value!)}'
                    : ''),
                style: const TextStyle(fontSize: 12),
              ),
            ),
            TextButton(
              onPressed: () => controller.resetFilters(),
              child: const Text('Reset'),
              style: TextButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 0),
              ),
            ),
          ],
        ),
      );
    });
  }
  
  Widget _buildPagination() {
    return Obx(() {
      final paginatedLength = controller.paginatedData.length;
      final totalItems = controller.totalItems.value;
      final currentPage = controller.currentPage.value;
      final totalPages = controller.totalPages.value;

      return Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.3),
              blurRadius: 4,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Showing $paginatedLength of $totalItems entries',
                    style: const TextStyle(fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.navigate_before),
                      onPressed: currentPage > 1
                          ? () => controller.previousPage()
                          : null,
                      iconSize: 20,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Page $currentPage of $totalPages',
                      style: const TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.navigate_next),
                      onPressed: currentPage < totalPages
                          ? () => controller.nextPage()
                          : null,
                      iconSize: 20,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      );
    });
  }
  
  void _showFilterDialog(BuildContext context) {
    DateTime? tempStartDate = controller.startDate.value;
    DateTime? tempEndDate = controller.endDate.value;
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Filter Data'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ListTile(
              //   contentPadding: EdgeInsets.zero,
              //   title: const Text('Start Date'),
              //   subtitle: Text(
              //     tempStartDate != null 
              //         ? DateFormat('dd/MM/yyyy').format(tempStartDate!)
              //         : 'Not set',
              //   ),
              //   trailing: const Icon(Icons.calendar_today),
              //   onTap: () async {
              //     final date = await showDatePicker(
              //       context: context,
              //       initialDate: tempStartDate ?? DateTime.now(),
              //       firstDate: DateTime(2020),
              //       lastDate: DateTime(2030),
              //     );
              //     if (date != null) {
              //       tempStartDate = date;
              //     }
              //   },
              // ),
              // ListTile(
              //   contentPadding: EdgeInsets.zero,
              //   title: const Text('End Date'),
              //   subtitle: Text(
              //     tempEndDate != null 
              //         ? DateFormat('dd/MM/yyyy').format(tempEndDate!)
              //         : 'Not set',
              //   ),
              //   trailing: const Icon(Icons.calendar_today),
              //   onTap: () async {
              //     final date = await showDatePicker(
              //       context: context,
              //       initialDate: tempEndDate ?? DateTime.now(),
              //       firstDate: DateTime(2020),
              //       lastDate: DateTime(2030),
              //     );
              //     if (date != null) {
              //       tempEndDate = date;
              //     }
              //   },
              // ),
              const SizedBox(height: 8),
              StatefulBuilder(
                builder: (context, setState) {
                  return Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      const Text('Sort:'),
                      ChoiceChip(
                        label: const Text('Newest First'),
                        selected: controller.isDescending.value,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => controller.isDescending.value = true);
                          }
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Oldest First'),
                        selected: !controller.isDescending.value,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => controller.isDescending.value = false);
                          }
                        },
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                controller.setStartDate(tempStartDate);
                controller.setEndDate(tempEndDate);
                Get.back();
              },
              child: const Text('Apply'),
            ),
          ],
        );
      },
    );
  }
}