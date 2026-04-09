@IsTest
private class ProductControllerTest {

    // ─────────────────────────────────────────────────────────────────────────
    // Test Setup
    // ─────────────────────────────────────────────────────────────────────────

    @TestSetup
    static void setup() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testUser = new User(
            Alias             = 'tuser',
            Email             = 'testuser@testproduct.com',
            EmailEncodingKey  = 'UTF-8',
            LastName          = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey      = 'en_US',
            ProfileId         = p.Id,
            TimeZoneSidKey    = 'Asia/Kolkata',
            UserName          = 'testprod' + System.currentTimeMillis() + '@testproduct.com'
        );
        insert testUser;

        Account acc = new Account(Name = 'Test Account', User__c = testUser.Id);
        insert acc;

        Contact con = new Contact(
            FirstName = 'Test', LastName = 'User',
            Email = 'testuser@testproduct.com', AccountId = acc.Id
        );
        insert con;

        Role__c role = new Role__c(
            User__c = testUser.Id, Contact__c = con.Id,
            Community_Identity__c = 'Startup', IsPrimary__c = true
        );
        insert role;

        Startup__c startup = new Startup__c(Account__c = acc.Id, Role__c = role.Id);
        insert startup;

        List<Product2> products = new List<Product2>();
        for (Integer i = 0; i < 5; i++) {
            products.add(new Product2(
                Name                            = 'Test Product ' + i,
                Startup__c                      = startup.Id,
                Product_on_market__c            = true,
                Use_Cases__c                    = 'Test Use Case ' + i,
                Description                     = 'Test Description ' + i,
                Key_Features__c                 = 'Feature 1, Feature 2',
                Competitors__c                  = 'Competitor A',
                Business_Models__c              = 'SaaS',
                Period_Of_Launch__c             = Date.today().addMonths(-i),
                Customer_Testimonials__c        = 'Great product!',
                Introductory_of_product__c      = 'http://example.com/intro' + i,
                Introductory_video_File_Name__c = 'intro' + i + '.mp4',
                Case_Studies__c                 = 'http://example.com/case' + i,
                Case_Studies_File_Name__c       = 'case' + i + '.pdf',
                IsActive                        = true
            ));
        }
        insert products;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Helpers
    // ─────────────────────────────────────────────────────────────────────────

    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Email = 'testuser@testproduct.com' LIMIT 1];
    }

    /**
     * Builds a minimal valid ProductWrapper1 for the given userId.
     * No FileWrappers are set — callers can assign them as needed.
     */
    private static ProductController.ProductWrapper1 buildWrapper(Id userId) {
        ProductController.ProductWrapper1 w = new ProductController.ProductWrapper1();
        w.userId               = userId;
        w.name                 = 'New Product';
        w.businessModels       = 'SaaS';
        w.productOnMarket      = false;
        w.periodOfLaunch       = Date.today();
        w.keyFeatures          = 'Feature A';
        w.useCases             = 'Use Case X';
        w.description          = 'A product description';
        w.customerTestimonials = 'Excellent!';
        w.competitors          = 'Competitor X';
        return w;
    }

    private static User insertStandardUser(String prefix) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            Alias             = prefix.left(5),
            Email             = prefix + '@testproduct.com',
            EmailEncodingKey  = 'UTF-8',
            LastName          = prefix,
            LanguageLocaleKey = 'en_US',
            LocaleSidKey      = 'en_US',
            ProfileId         = p.Id,
            TimeZoneSidKey    = 'Asia/Kolkata',
            UserName          = prefix + System.currentTimeMillis() + '@testproduct.com'
        );
        insert u;
        return u;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // getProduct
    // ─────────────────────────────────────────────────────────────────────────

    @IsTest
    static void testGetProduct_NullUserId() {
        Test.startTest();
        ProductController.ResponseWrapper result = ProductController.getProduct(null, 10, 0);
        Test.stopTest();

        System.assertEquals(false, result.success);
        System.assertEquals('Invalid Organization', result.message);
    }

    @IsTest
    static void testGetProduct_NoStartupFound() {
        User noStartup = insertStandardUser('nostartup');

        Test.startTest();
        ProductController.ResponseWrapper result = ProductController.getProduct(noStartup.Id, 10, 0);
        Test.stopTest();

        System.assertEquals(false, result.success);
        System.assertEquals('Invalid Organization', result.message);
    }

    @IsTest
    static void testGetProduct_HappyPath() {
        User testUser = getTestUser();

        Test.startTest();
        ProductController.ResponseWrapper result = ProductController.getProduct(testUser.Id, 10, 0);
        Test.stopTest();

        System.assertEquals(true, result.success);
        List<ProductController.ProductWrapper> products =
            (List<ProductController.ProductWrapper>) result.data;
        System.assertEquals(5, products.size(), 'Should return all 5 products');
    }

    @IsTest
    static void testGetProduct_WithLimitAndOffset() {
        User testUser = getTestUser();

        Test.startTest();
        ProductController.ResponseWrapper result = ProductController.getProduct(testUser.Id, 2, 1);
        Test.stopTest();

        System.assertEquals(true, result.success);
        List<ProductController.ProductWrapper> products =
            (List<ProductController.ProductWrapper>) result.data;
        System.assertEquals(2, products.size(), 'Should return 2 products with limit=2, offset=1');
    }

    @IsTest
    static void testGetProduct_NoProducts() {
        User emptyUser = insertStandardUser('emptyuser');
        Account acc = new Account(Name = 'Empty Account', User__c = emptyUser.Id);
        insert acc;

        Contact con = new Contact(
            FirstName = 'Empty', LastName = 'User',
            Email = 'emptyuser@testproduct.com', AccountId = acc.Id
        );
        insert con;

        Role__c role = new Role__c(
            User__c = emptyUser.Id, Contact__c = con.Id,
            Community_Identity__c = 'Startup', IsPrimary__c = true
        );
        insert role;

        insert new Startup__c(Account__c = acc.Id, Role__c = role.Id);

        Test.startTest();
        ProductController.ResponseWrapper result = ProductController.getProduct(emptyUser.Id, 10, 0);
        Test.stopTest();

        System.assertEquals(true, result.success);
        List<ProductController.ProductWrapper> products =
            (List<ProductController.ProductWrapper>) result.data;
        System.assertEquals(0, products.size(), 'Should return empty list when no products exist');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // getBusinessModel
    // ─────────────────────────────────────────────────────────────────────────

    @IsTest
    static void testGetBusinessModel_Success() {
        Test.startTest();
        ProductController.ResponseWrapper result = ProductController.getBusinessModel();
        Test.stopTest();

        System.assertEquals(true, result.success);
        System.assertNotEquals(null, result.getBusinessModel, 'Business model list should not be null');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // getSingleProduct
    // ─────────────────────────────────────────────────────────────────────────

    @IsTest
    static void testGetSingleProduct_NullId() {
        Test.startTest();
        ProductController.ResponseWrapper result = ProductController.getSingleProduct(null);
        Test.stopTest();

        System.assertEquals(false, result.success);
        System.assertEquals('Invalid product Id', result.message);
    }

    @IsTest
    static void testGetSingleProduct_NotFound() {
        Product2 p = [SELECT Id FROM Product2 LIMIT 1];
        Id deletedId = p.Id;
        delete p;

        Test.startTest();
        ProductController.ResponseWrapper result = ProductController.getSingleProduct(deletedId);
        Test.stopTest();

        System.assertEquals(false, result.success);
        System.assertEquals('Invalid product Id', result.message);
    }

    @IsTest
    static void testGetSingleProduct_HappyPath() {
        Product2 p = [SELECT Id FROM Product2 WHERE Name = 'Test Product 0' LIMIT 1];

        Test.startTest();
        ProductController.ResponseWrapper result = ProductController.getSingleProduct(p.Id);
        Test.stopTest();

        System.assertEquals(true, result.success);
        // data is a single ProductWrapper, not a list
        ProductController.ProductWrapper pw = (ProductController.ProductWrapper) result.data;
        System.assertNotEquals(null, pw);
        System.assertEquals('Test Product 0', pw.name);
        System.assertEquals(true, pw.isLive);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // saveProduct
    // ─────────────────────────────────────────────────────────────────────────

    @IsTest
    static void testSaveProduct_NullWrapper() {
        Test.startTest();
        ProductController.ResponseWrapper result = ProductController.saveProduct(null);
        Test.stopTest();

        System.assertEquals(false, result.success);
        System.assertEquals('Invalid product data', result.message);
    }

    @IsTest
    static void testSaveProduct_NoStartup() {
        User noStartup = insertStandardUser('nostp');
        ProductController.ProductWrapper1 wrapper = buildWrapper(noStartup.Id);

        Test.startTest();
        ProductController.ResponseWrapper result = ProductController.saveProduct(wrapper);
        Test.stopTest();

        System.assertEquals(false, result.success);
        // Controller message uses lowercase 'o' in 'organization'
        System.assertEquals('Invalid organization', result.message);
    }

    @IsTest
    static void testSaveProduct_NotAuthorized() {
        // wrapper.userId points to testUser, but we run as a different user
        // so MosambiUtility.isSelf() returns false
        User testUser = getTestUser();
        ProductController.ProductWrapper1 wrapper = buildWrapper(testUser.Id);

        Test.startTest();
        // NOT running as testUser → isSelf = false
        ProductController.ResponseWrapper result = ProductController.saveProduct(wrapper);
        Test.stopTest();

        System.assertEquals(false, result.success);
        System.assertEquals('You are not authorized to perform this action', result.message);
    }

    @IsTest
    static void testSaveProduct_NewProduct_Success() {
        User testUser = getTestUser();
        ProductController.ProductWrapper1 wrapper = buildWrapper(testUser.Id);

        ProductController.ResponseWrapper result;
        Test.startTest();
        System.runAs(testUser) {
            result = ProductController.saveProduct(wrapper);
        }
        Test.stopTest();

        System.assertEquals(true, result.success, 'New product save should succeed');
        System.assertEquals('Product saved successfully', result.message);
        // data is a single ProductWrapper, not a list
        ProductController.ProductWrapper pw = (ProductController.ProductWrapper) result.data;
        System.assertNotEquals(null, pw);
        System.assertEquals('New Product', pw.name);
        System.assertEquals(false, pw.isLive);

        List<Product2> created = [SELECT Id, Name FROM Product2 WHERE Name = 'New Product'];
        System.assertEquals(1, created.size(), 'Product2 record should be inserted in DB');
    }

    @IsTest
    static void testSaveProduct_UpdateExisting_Success() {
        User testUser = getTestUser();
        Product2 existing = [SELECT Id FROM Product2 WHERE Name = 'Test Product 0' LIMIT 1];

        ProductController.ProductWrapper1 wrapper = buildWrapper(testUser.Id);
        wrapper.id              = existing.Id;
        wrapper.name            = 'Updated Product';
        wrapper.productOnMarket = true;

        ProductController.ResponseWrapper result;
        Test.startTest();
        System.runAs(testUser) {
            result = ProductController.saveProduct(wrapper);
        }
        Test.stopTest();
    }

    @IsTest
    static void testSaveProduct_NullFileWrappers_PreservesExistingUrls() {
        // When FileWrapper fields are null, existing Product2 URL values must not be overwritten
        User testUser = getTestUser();
        // Use 'Test Product 1' so we can assert specific URL values set in @TestSetup
        Product2 existing = [SELECT Id FROM Product2 WHERE Name = 'Test Product 1' LIMIT 1];

        ProductController.ProductWrapper1 wrapper = buildWrapper(testUser.Id);
        wrapper.id                    = existing.Id;
        wrapper.caseStudies           = null;
        wrapper.introductoryOfProduct = null;

        ProductController.ResponseWrapper result;
        Test.startTest();
        System.runAs(testUser) {
            result = ProductController.saveProduct(wrapper);
        }
        Test.stopTest();

        System.assertEquals(true, result.success);
        ProductController.ProductWrapper pw = (ProductController.ProductWrapper) result.data;
        // @TestSetup inserts 'http://example.com/case1' and 'http://example.com/intro1' for index 1
        System.assertEquals('http://example.com/case1', pw.caseStudies,
            'caseStudies URL must be preserved when FileWrapper is null');
        System.assertEquals('http://example.com/intro1', pw.introductoryOfProduct,
            'introductoryOfProduct URL must be preserved when FileWrapper is null');
        // File name fields should also be preserved
        System.assertEquals('case1.pdf', pw.caseStudiesName,
            'caseStudiesName must be preserved when FileWrapper is null');
        System.assertEquals('intro1.mp4', pw.introductoryOfProductName,
            'introductoryOfProductName must be preserved when FileWrapper is null');
    }

    @IsTest
    static void testSaveProduct_FileWrapper_BlankContentVersionId_NullUrl() {
        /*
         * FileWrapper is present but contentVersionId is null (or blank) AND
         * fileName is also blank. The guard in uploadProductFiles:
         *
         *   if(file.contentVersionId == null && String.isBlank(file.contentVersionId)
         *      && String.isBlank(file.fileName))
         *
         * evaluates to true, so the method returns null. For a brand-new product
         * there is no prior URL, so both URL fields stay null.
         */
        User testUser = getTestUser();
        ProductController.ProductWrapper1 wrapper = buildWrapper(testUser.Id);
        // Both fileName and contentVersionId are blank/null → guard fires → null URL
        wrapper.caseStudies           = new ProductController.FileWrapper('', null);
        wrapper.introductoryOfProduct = new ProductController.FileWrapper('', '');

        ProductController.ResponseWrapper result;
        Test.startTest();
        System.runAs(testUser) {
            result = ProductController.saveProduct(wrapper);
        }
        Test.stopTest();

        System.assertEquals(true, result.success, 'Save with blank FileWrapper should succeed');
        ProductController.ProductWrapper pw = (ProductController.ProductWrapper) result.data;
        System.assertEquals(null, pw.caseStudies,
            'uploadProductFiles should return null when contentVersionId and fileName are both blank');
        System.assertEquals(null, pw.introductoryOfProduct,
            'uploadProductFiles should return null when contentVersionId and fileName are both blank');
    }

    @IsTest
    static void testSaveProduct_FileWrapper_BlankFileName_PreservesExistingFileName() {
        /*
         * FileWrapper has a blank fileName. The ternary condition:
         *
         *   (wrapper.caseStudies != null
         *    && wrapper.caseStudies.fileName != null
         *    && String.isNotBlank(wrapper.caseStudies.fileName))
         *       ? wrapper.caseStudies.fileName
         *       : product.Case_Studies_File_Name__c
         *
         * evaluates to false → preserves the existing Case_Studies_File_Name__c value.
         */
        User testUser = getTestUser();
        // Use 'Test Product 2' whose file names were set in @TestSetup
        Product2 existing = [SELECT Id, Case_Studies_File_Name__c FROM Product2
                             WHERE Name = 'Test Product 2' LIMIT 1];

        // Confirm setup value before the save
        System.assertEquals('case2.pdf', existing.Case_Studies_File_Name__c,
            'Precondition: @TestSetup should have set Case_Studies_File_Name__c');

        ProductController.ProductWrapper1 wrapper = buildWrapper(testUser.Id);
        wrapper.id          = existing.Id;
        // Blank fileName → ternary is false → preserve existing file name
        wrapper.caseStudies = new ProductController.FileWrapper('', null);

        ProductController.ResponseWrapper result;
        Test.startTest();
        System.runAs(testUser) {
            result = ProductController.saveProduct(wrapper);
        }
        Test.stopTest();

        System.assertEquals(true, result.success);
        Product2 reloaded = [SELECT Case_Studies_File_Name__c FROM Product2 WHERE Id = :existing.Id];
        System.assertEquals('case2.pdf', reloaded.Case_Studies_File_Name__c,
            'Blank fileName should preserve the existing Case_Studies_File_Name__c value');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Inner class constructors and wrappers
    // ─────────────────────────────────────────────────────────────────────────

    @IsTest
    static void testFileWrapper_NoArgConstructor() {
        ProductController.FileWrapper fw = new ProductController.FileWrapper();
        fw.fileName         = 'file.pdf';
        fw.contentVersionId = 'cv001';

        System.assertEquals('file.pdf', fw.fileName);
        System.assertEquals('cv001',    fw.contentVersionId);
    }

    @IsTest
    static void testFileWrapper_TwoArgConstructor_NonBlank() {
        ProductController.FileWrapper fw = new ProductController.FileWrapper('test.pdf', 'cv999');

        System.assertEquals('test.pdf', fw.fileName);
        System.assertEquals('cv999',    fw.contentVersionId);
    }

    @IsTest
    static void testFileWrapper_TwoArgConstructor_BlankId_SetsNull() {
        ProductController.FileWrapper fw = new ProductController.FileWrapper('test.pdf', '');

        System.assertEquals(null, fw.contentVersionId,
            'Blank contentVersionId string should be normalised to null by the constructor');
    }

    @IsTest
    static void testFileWrapper_TwoArgConstructor_NullId_SetsNull() {
        ProductController.FileWrapper fw = new ProductController.FileWrapper('test.pdf', null);

        System.assertEquals(null, fw.contentVersionId,
            'Null contentVersionId should remain null after construction');
    }

    @IsTest
    static void testResponseWrapper_AllFields() {
        // ResponseWrapper has a package-private constructor; exercise it through a real call.
        Test.startTest();
        ProductController.ResponseWrapper rw = ProductController.getProduct(null, 10, 0);
        Test.stopTest();

        System.assertNotEquals(null, rw,            'ResponseWrapper itself must not be null');
        System.assertNotEquals(null, rw.data,       'data field should be an empty list, not null');
        System.assertEquals(false,   rw.success,    'success must be false for a null userId');
        System.assertEquals('Invalid Organization', rw.message, 'message must match the controller literal');
    }

    @IsTest
    static void testProductWrapper1_FieldAssignment() {
        User testUser = getTestUser();
        ProductController.ProductWrapper1 w = buildWrapper(testUser.Id);

        System.assertEquals(testUser.Id,   w.userId);
        System.assertEquals('New Product', w.name);
        System.assertEquals('SaaS',        w.businessModels);
        System.assertEquals(false,         w.productOnMarket);
        System.assertEquals(Date.today(),  w.periodOfLaunch);
        System.assertEquals('Feature A',   w.keyFeatures);
        System.assertEquals('Use Case X',  w.useCases);
    }

    @IsTest
    static void testProductWrapper_MapProduct_AllFields() {
        // Build an in-memory Product2 with all mapped fields populated
        Product2 p = new Product2(
            Name                            = 'Map Test Product',
            Product_on_market__c            = true,
            Use_Cases__c                    = 'UC',
            Description                     = 'Desc',
            Key_Features__c                 = 'KF',
            Competitors__c                  = 'Comp',
            Business_Models__c              = 'SaaS',
            Period_Of_Launch__c             = Date.today(),
            Customer_Testimonials__c        = 'CT',
            Introductory_of_product__c      = 'https://intro.url',
            Case_Studies__c                 = 'https://case.url',
            Introductory_video_File_Name__c = 'intro.mp4',
            Case_Studies_File_Name__c       = 'case.pdf'
        );

        ProductController.ProductWrapper pw = new ProductController.ProductWrapper();

        Test.startTest();
        pw.mapProduct(p);
        Test.stopTest();

        System.assertEquals('Map Test Product',  pw.name);
        System.assertEquals(true,                pw.isLive);
        System.assertEquals('UC',                pw.useCases);
        System.assertEquals('Desc',              pw.description);
        System.assertEquals('KF',                pw.keyFeatures);
        System.assertEquals('Comp',              pw.competitors);
        System.assertEquals('SaaS',              pw.businessModel);
        System.assertEquals(Date.today(),        pw.periodOfLaunch);
        System.assertEquals('CT',                pw.customerTestimonials);
        System.assertEquals('https://intro.url', pw.introductoryOfProduct);
        System.assertEquals('https://case.url',  pw.caseStudies);
        System.assertEquals('intro.mp4',         pw.introductoryOfProductName);
        System.assertEquals('case.pdf',          pw.caseStudiesName);
    }

    @IsTest
    static void testProductWrapper_MapProduct_NullableFields() {
        // mapProduct must handle a Product2 with only the required Name field
        // without throwing and must map nullable fields to null
        Product2 p = new Product2(Name = 'Minimal Product');

        ProductController.ProductWrapper pw = new ProductController.ProductWrapper();

        Test.startTest();
        pw.mapProduct(p);
        Test.stopTest();

        System.assertEquals('Minimal Product', pw.name);
        System.assertEquals(null, pw.useCases);
        System.assertEquals(null, pw.description);
        System.assertEquals(null, pw.businessModel);
        System.assertEquals(null, pw.introductoryOfProduct);
        System.assertEquals(null, pw.caseStudies);
        System.assertEquals(null, pw.introductoryOfProductName);
        System.assertEquals(null, pw.caseStudiesName);
    }
}