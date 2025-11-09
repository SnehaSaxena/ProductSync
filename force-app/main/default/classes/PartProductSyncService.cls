public with sharing class PartProductSyncService {

    public static void syncPartsWithProducts() {
        // Restrict execution to System Admin or CQ Product Admin
        if (!isAuthorizedUser()) {
            throw new SecurityException('User not authorized to run this job.');
        }

        List<SQX_Part__c> partsToSync = [
            SELECT Id, Name, SQX_Part_Number__c, Active__c, Product__c
            FROM SQX_Part__c
            WHERE Active__c = true AND Product__c = null
        ];

        if (partsToSync.isEmpty()) return;

        // Collect unique keys
        Set<String> partNumbers = new Set<String>();
        for (SQX_Part__c part : partsToSync) {
            if (part.SQX_Part_Number__c != null)
                partNumbers.add(part.SQX_Part_Number__c);
        }

        // Fetch existing Products
        Map<String, Product2> existingProducts = new Map<String, Product2>(
            [SELECT Id, Name, ProductCode FROM Product2 WHERE ProductCode IN :partNumbers]
        );

        List<Product2> newProducts = new List<Product2>();
        List<SQX_Part__c> partsToUpdate = new List<SQX_Part__c>();

        for (SQX_Part__c part : partsToSync) {
            Product2 product = existingProducts.get(part.SQX_Part_Number__c);
            if (product != null) {
                part.Product__c = product.Id;
                partsToUpdate.add(part);
            } else {
                Product2 newProd = new Product2(
                    Name = part.Name,
                    ProductCode = part.SQX_Part_Number__c,
                    IsActive = true
                );
                newProducts.add(newProd);
            }
        }

        if (!newProducts.isEmpty()) {
            insert newProducts;
            for (Product2 prod : newProducts) {
                existingProducts.put(prod.ProductCode, prod);
            }
        }

        for (SQX_Part__c part : partsToSync) {
            if (part.Product__c == null && existingProducts.containsKey(part.SQX_Part_Number__c)) {
                part.Product__c = existingProducts.get(part.SQX_Part_Number__c).Id;
                partsToUpdate.add(part);
            }
        }

        if (!partsToUpdate.isEmpty()) {
            update partsToUpdate;
        }
    }

    private static Boolean isAuthorizedUser() {
        String profileName = [SELECT Name FROM Profile WHERE Id = :UserInfo.getProfileId()].Name;
        if (profileName == 'System Administrator') return true;
        return FeatureManagement.checkPermission('CQ_Product_Admin');
    }
}