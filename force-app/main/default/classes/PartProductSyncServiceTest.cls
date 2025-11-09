@IsTest
private class PartProductSyncServiceTest {

    @TestSetup
    static void setupData() {
        // Create sample parts
        List<SQX_Part__c> parts = new List<SQX_Part__c>{
            new SQX_Part__c(Name='Part A', SQX_Part_Number__c='P001', Active__c=true),
            new SQX_Part__c(Name='Part B', SQX_Part_Number__c='P002', Active__c=true),
            new SQX_Part__c(Name='Part C', SQX_Part_Number__c='P003', Active__c=true)
        };
        insert parts;

        // Create existing product for Part B
        insert new Product2(Name='Part B', ProductCode='P002', IsActive=true);
    }

    @IsTest
    static void testSyncWithExistingProduct() {
        Test.startTest();
        PartProductSyncService.syncPartsWithProducts();
        Test.stopTest();

        // Validate existing product was linked
        SQX_Part__c linkedPart = [SELECT Product__r.ProductCode FROM SQX_Part__c WHERE SQX_Part_Number__c = 'P002' LIMIT 1];
        System.assertEquals('P002', linkedPart.Product__r.ProductCode);
    }

    @IsTest
    static void testSyncCreatesNewProduct() {
        Test.startTest();
        PartProductSyncService.syncPartsWithProducts();
        Test.stopTest();

        // Check that new product for Part A was created
        Product2 newProd = [SELECT ProductCode FROM Product2 WHERE ProductCode='P001' LIMIT 1];
        System.assertEquals('P001', newProd.ProductCode);
    }

    @IsTest
    static void testInactivePartsSkipped() {
        SQX_Part__c inactivePart = new SQX_Part__c(Name='Inactive', SQX_Part_Number__c='P009', Active__c=false);
        insert inactivePart;

        Test.startTest();
        PartProductSyncService.syncPartsWithProducts();
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Product2 WHERE ProductCode='P009']);
    }

    @IsTest
    static void testUnauthorizedUserThrowsError() {
        // Run as a non-admin user
        Profile p = [SELECT Id FROM Profile WHERE Name != 'System Administrator' LIMIT 1];
        User u = new User(
            Alias='testusr',
            Email='test@example.com',
            EmailEncodingKey='UTF-8',
            LastName='Test',
            LanguageLocaleKey='en_US',
            LocaleSidKey='en_US',
            ProfileId=p.Id,
            TimeZoneSidKey='GMT',
            Username='testuser_' + System.currentTimeMillis() + '@example.com'
        );
        insert u;

        System.runAs(u) {
            Boolean exceptionThrown = false;
            try {
                PartProductSyncService.syncPartsWithProducts();
            } catch (Exception e) {
                exceptionThrown = true;
            }
            System.assertEquals(true, exceptionThrown, 'Unauthorized user should not be allowed.');
        }
    }
}