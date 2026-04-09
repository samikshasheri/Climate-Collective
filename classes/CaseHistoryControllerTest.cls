@IsTest
public class CaseHistoryControllerTest {

    @IsTest
    static void testGetCases() {

        insert new List<Case>{
            new Case(
                Subject = 'Test Case 1',
                Status = 'New',
                Priority = 'Medium',
                Origin = 'Phone'
            ),
            new Case(
                Subject = 'Test Case 2',
                Status = 'New',
                Priority = 'High',
                Origin = 'Email'
            )
        };

        Test.startTest();
        List<Case> cases = CaseHistoryController.getCases();
        Test.stopTest();

        System.assertEquals(2, cases.size());
    }
}