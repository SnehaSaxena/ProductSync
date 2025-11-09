global class PartProductSyncScheduler implements Schedulable {
    global void execute(SchedulableContext sc) {
        PartProductSyncService.syncPartsWithProducts();
    }
}