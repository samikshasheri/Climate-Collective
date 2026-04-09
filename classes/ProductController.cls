public with sharing class ProductController {
    @AuraEnabled
    public static ResponseWrapper getProduct(String userId, Integer limitSize, Integer offsetSize){
        try {
            if(userId == null) {
                return (new ResponseWrapper(new List<ProductWrapper>(), false, 'Invalid Organization'));
            }
            List<Startup__c> accountRelation =
                [SELECT Id FROM Startup__c WHERE Account__r.User__c =: userId];
            if(accountRelation.isEmpty()) {
                return (new ResponseWrapper(new List<ProductWrapper>(), false, 'Invalid Organization'));
            }
            List<Product2> products = [
                SELECT Id, Name, Product_on_market__c, Use_Cases__c,
                Description, Key_Features__c, Competitors__c, Business_Models__c,
                Period_Of_Launch__c, Customer_Testimonials__c,
                Introductory_of_product__c, Case_Studies__c,
                Introductory_video_File_Name__c, Case_Studies_File_Name__c
                FROM Product2
                WHERE Startup__c =: accountRelation[0].Id
                ORDER BY CreatedDate DESC
                LIMIT :limitSize
                OFFSET :offsetSize
                ];
            List<ProductWrapper> wrappedProducts = new List<ProductWrapper>();
            for(Product2 p : products) {
                ProductWrapper pw = new ProductWrapper();
                pw.mapProduct(p);
                wrappedProducts.add(pw);
            }
            
            return (new ResponseWrapper(wrappedProducts, true, ''));
        }catch (Exception e) {
            return (new ResponseWrapper(new List<ProductWrapper>(), false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static ResponseWrapper getBusinessModel(){
        try {
            List<String> businessModel =
                MosambiUtility.getPicklistValues(
                'Product2',
            'Business_Models__c'
                );
            ResponseWrapper wrapper = new ResponseWrapper(new List<ProductWrapper>(), true, '');
            wrapper.getBusinessModel = businessModel;
            return wrapper;
        } catch (Exception e) {
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    public class ProductWrapper {
        @AuraEnabled public Id id { get; set; }
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public Boolean isLive { get; set; }
        @AuraEnabled public String description { get; set; }
        @AuraEnabled public String keyFeatures { get; set; }
        @AuraEnabled public String useCases { get; set; }
        @AuraEnabled public String competitors { get; set; }
        @AuraEnabled public String businessModel { get; set; }
        @AuraEnabled public Date periodOfLaunch{get; set;}
        @AuraEnabled public String customerTestimonials{get; set;}
        @AuraEnabled public String introductoryOfProduct{get; set;}
        @AuraEnabled public String caseStudies{get; set;}
        @AuraEnabled public String introductoryOfProductName { get; set; }
        @AuraEnabled public String caseStudiesName { get; set; }
        public void mapProduct(Product2 p) {
            this.id = p.id;
            this.name = p.Name;
            this.isLive = p.Product_on_market__c;
            this.description = p.Description;
            this.keyFeatures = p.Key_Features__c;
            this.useCases = p.Use_Cases__c;
            this.competitors = p.Competitors__c;
            this.businessModel = p.Business_Models__c;
            this.periodOfLaunch = p.Period_Of_Launch__c;
            this.customerTestimonials = p.Customer_Testimonials__c;
            this.introductoryOfProduct = p.Introductory_of_product__c;
            this.caseStudies = p.Case_Studies__c;
            this.introductoryOfProductName = p.Introductory_video_File_Name__c;
            this.caseStudiesName = p.Case_Studies_File_Name__c;
        }
    }
    /* ================= SAVE PRODUCT ================= */
    @AuraEnabled
    public static ResponseWrapper saveProduct(ProductWrapper1 wrapper) {
        try {
            if (wrapper == null) {
                return (new ResponseWrapper(new List<ProductWrapper>(), false, 'Invalid product data'));
            }
            List<Startup__c> startup =
                [SELECT Id FROM Startup__c WHERE Account__r.User__c =: wrapper.userId];
            if(startup.isEmpty()) {
                return (new ResponseWrapper(new List<ProductWrapper>(), false, 'Invalid organization'));
            }
            Boolean isSelf = MosambiUtility.isSelf(wrapper.userId);
            if(!isSelf) {
                return (new ResponseWrapper(new List<ProductWrapper>(), false, 'You are not authorized to perform this action'));
            }
            Product2 product = wrapper.id != null
                ? [SELECT Id, Name, Product_on_market__c, Use_Cases__c,
                Description, Key_Features__c, Competitors__c, Business_Models__c,
                Period_Of_Launch__c, Customer_Testimonials__c,
                Introductory_of_product__c, Case_Studies__c,
                Introductory_video_File_Name__c, Case_Studies_File_Name__c FROM Product2 WHERE Id = :wrapper.id LIMIT 1]
                : new Product2();
            product.IsActive = true;
            product.Startup__c = startup[0].Id;
            product.Name = wrapper.name;
            product.Business_Models__c = wrapper.businessModels;
            product.Product_on_market__c = wrapper.productOnMarket;
            product.Period_Of_Launch__c = wrapper.periodOfLaunch;
            product.Key_Features__c = wrapper.keyFeatures;
            product.Use_Cases__c = wrapper.useCases;
            product.Description = wrapper.description;
            product.Customer_Testimonials__c = wrapper.customerTestimonials;
            product.Competitors__c = wrapper.competitors;
            product.Case_Studies__c = wrapper.caseStudies != null ? uploadProductFiles(wrapper.caseStudies) : product.Case_Studies__c;
            product.Case_Studies_File_Name__c = (wrapper.caseStudies != null && wrapper.caseStudies.fileName != null && String.isNotBlank(wrapper.caseStudies.fileName) )? wrapper.caseStudies.fileName : product.Case_Studies_File_Name__c;
            product.Introductory_of_product__c = wrapper.introductoryOfProduct != null ? uploadProductFiles(wrapper.introductoryOfProduct) : product.Introductory_of_product__c;
            product.Introductory_video_File_Name__c = (wrapper.introductoryOfProduct != null && wrapper.introductoryOfProduct.fileName != null && String.isNotBlank(wrapper.introductoryOfProduct.fileName) )? wrapper.introductoryOfProduct.fileName : product.Introductory_video_File_Name__c;
            upsert product;
            ProductWrapper wrap = new ProductWrapper();
            wrap.mapProduct(product);
            return (new ResponseWrapper(wrap, true, 'Product saved successfully'));
            // return wrap;
        } catch (Exception e) {
            IntegrationLogs.logIntegration('ProductController.saveProduct', e.getMessage() + e.getStackTraceString() + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    @AuraEnabled
    public static ResponseWrapper getSingleProduct(Id productId) {
        try {
            if(productId == null) {
                return new ResponseWrapper(null, false, 'Invalid product Id');
            }
            
            List<Product2> product = [
                SELECT Id, Name, Product_on_market__c, Use_Cases__c,
                Description, Key_Features__c, Competitors__c, Business_Models__c,
                Period_Of_Launch__c, Customer_Testimonials__c,
                Introductory_of_product__c, Case_Studies__c,
                Introductory_video_File_Name__c, Case_Studies_File_Name__c
                FROM Product2
                WHERE Id =: productId
                ];
            
            if(product.isEmpty()) {
                return new ResponseWrapper(null, false, 'Invalid product Id');
            }
            ProductWrapper wrappedProduct = new ProductWrapper();
            wrappedProduct.mapProduct(product[0]);
            
            return (new ResponseWrapper(wrappedProduct, true, ''));
        }catch (Exception e) {
            IntegrationLogs.logIntegration('ProductController.saveProduct', e.getMessage() + ' ' + e.getStackTraceString() + ' ' + e.getLineNumber());
            return (new ResponseWrapper(null, false, 'Internal Server Error'));
        }
    }
    
    private static String uploadProductFiles(FileWrapper file) {
        
        if(file.contentVersionId == null && String.isBlank(file.contentVersionId) && String.isBlank(file.fileName)) {
            return null;
        }
        FileUploadController.UploadResult result = FileUploadController.generatePublicURL(file.contentVersionId);
        
        return result.distributionPublicUrl;
    }
    
    public class FileWrapper {
        @AuraEnabled public String fileName { get; set; }
        @AuraEnabled public String contentVersionId { get; set; }
        
        public FileWrapper() {}
        
        public FileWrapper(String fileName, String contentVersionId) {
            this.fileName = fileName;
            this.contentVersionId = String.isNotBlank(contentVersionId) ? contentVersionId : null;
        }
    }
    
    public class ResponseWrapper {
        @AuraEnabled public Object data {get; set;}
        @AuraEnabled public List<String> getBusinessModel {get; set;}
        @AuraEnabled public Boolean success {get; set;}
        @AuraEnabled public String message {get; set;}
        
        ResponseWrapper( Object data, Boolean success, String message) {
            this.data = data;
            this.success = success;
            this.message = message;
        }
    }
    /* ================= WRAPPER ================= */
    public class ProductWrapper1 {
        @AuraEnabled public Id id {get; set;}
        @AuraEnabled public Id userId{get; set;}
        @AuraEnabled public String name{get; set;}
        @AuraEnabled public String businessModels{get; set;}
        @AuraEnabled public Boolean productOnMarket{get; set;}
        @AuraEnabled public Date periodOfLaunch{get; set;}
        @AuraEnabled public String keyFeatures{get; set;}
        @AuraEnabled public String useCases{get; set;}
        @AuraEnabled public String description{get; set;}
        @AuraEnabled public String customerTestimonials{get; set;}
        @AuraEnabled public String competitors{get; set;}
        @AuraEnabled public FileWrapper introductoryOfProduct{get; set;}
        @AuraEnabled public FileWrapper caseStudies{get; set;}
    }
    
}