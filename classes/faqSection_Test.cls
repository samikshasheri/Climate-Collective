@IsTest
public class faqSection_Test {

    @IsTest
    static void testGetImageUrl() {

        ContentVersion cv = new ContentVersion(
            Title = 'FAQ Test Image',
            PathOnClient = 'FAQTestImage.png',
            VersionData = Blob.valueOf('Test image content')
        );
        insert cv;

        ContentVersion insertedCV = [
            SELECT ContentDocumentId
            FROM ContentVersion
            WHERE Id = :cv.Id
            LIMIT 1
        ];

        
        Test.startTest();
        String imageUrl = faqSection.getImageUrl(insertedCV.ContentDocumentId);
        Test.stopTest();

        System.assertNotEquals(
            null,
            imageUrl,
            'Image URL should not be null'
        );

        System.assert(
            imageUrl.contains('/sfsites/c/file-asset/'),
            'Returned URL should be an Experience Cloud file-asset URL'
        );

        System.assert(
            imageUrl.contains(insertedCV.ContentDocumentId),
            'Returned URL should contain the ContentDocumentId'
        );
    }
}