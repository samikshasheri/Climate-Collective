@IsTest
private class ClimateFooterControllerTest {

    @IsTest
    static void testGetFooterSettings() {
        Test.startTest();
        ClimateFooterController.ResponseWrapper response =
            ClimateFooterController.getFooterSettings();
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');

        if (response.success) {
            System.assertEquals('', response.message, 'Message should be blank on success');
            System.assertNotEquals(null, response.data, 'Data should not be null');

            ClimateFooterController.FooterLinksWrapper data =
                (ClimateFooterController.FooterLinksWrapper) response.data;

            System.assertNotEquals(null, data, 'Footer data should not be null');
        } else {
            System.assertEquals(
                'Footer links configuration not found',
                response.message,
                'Failure message should match when metadata record is missing'
            );
            System.assertEquals(null, response.data, 'Data should be null when metadata is missing');
        }
    }

    @IsTest
    static void testGetSupportCaseSettings() {
        Test.startTest();
        ClimateFooterController.ResponseWrapper response =
            ClimateFooterController.getSupportCaseSettings();
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');

        if (response.success) {
            System.assertEquals('', response.message, 'Message should be blank on success');
            System.assertNotEquals(null, response.data, 'Data should not be null');

            ClimateFooterController.SupportCaseWrapper data =
                (ClimateFooterController.SupportCaseWrapper) response.data;

            System.assertNotEquals(null, data, 'Support case data should not be null');
        } else {
            System.assertEquals(
                'Support case configuration not found',
                response.message,
                'Failure message should match when metadata record is missing'
            );
            System.assertEquals(null, response.data, 'Data should be null when metadata is missing');
        }
    }

    @IsTest
    static void testGetFooterSettings_CatchBlock() {
        ClimateFooterController.throwTestException = true;

        Test.startTest();
        ClimateFooterController.ResponseWrapper response =
            ClimateFooterController.getFooterSettings();
        Test.stopTest();

        System.assertEquals(false, response.success);
        System.assertEquals('Internal Server Error', response.message);
        System.assertEquals(null, response.data);

        ClimateFooterController.throwTestException = false;
    }

    @IsTest
    static void testGetSupportCaseSettings_CatchBlock() {
        ClimateFooterController.throwTestException = true;

        Test.startTest();
        ClimateFooterController.ResponseWrapper response =
            ClimateFooterController.getSupportCaseSettings();
        Test.stopTest();

        System.assertEquals(false, response.success);
        System.assertEquals('Internal Server Error', response.message);
        System.assertEquals(null, response.data);

        ClimateFooterController.throwTestException = false;
    }

    @IsTest
    static void testFooterLinksWrapperConstructor() {
        ClimateFooterController.FooterLinksWrapper wrapper =
            new ClimateFooterController.FooterLinksWrapper(
                'info@test.com',
                'https://instagram.com/test',
                'https://linkedin.com/company/test',
                'Line 1\nLine 2'
            );

        System.assertEquals('info@test.com', wrapper.email);
        System.assertEquals('https://instagram.com/test', wrapper.instagram);
        System.assertEquals('https://linkedin.com/company/test', wrapper.linkedin);
        System.assertEquals('Line 1\nLine 2', wrapper.address);
    }

    @IsTest
    static void testSupportCaseWrapperConstructor() {
        ClimateFooterController.SupportCaseWrapper wrapper =
            new ClimateFooterController.SupportCaseWrapper(
                'support@test.com',
                '+91-9876543210'
            );

        System.assertEquals('support@test.com', wrapper.supportEmail);
        System.assertEquals('+91-9876543210', wrapper.phoneNumber);
    }

    @IsTest
    static void testResponseWrapperConstructor() {
        ClimateFooterController.ResponseWrapper wrapper =
            new ClimateFooterController.ResponseWrapper(
                'sample data',
                true,
                'Success'
            );

        System.assertEquals('sample data', wrapper.data);
        System.assertEquals(true, wrapper.success);
        System.assertEquals('Success', wrapper.message);
    }
}