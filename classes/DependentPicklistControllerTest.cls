@IsTest
public class DependentPicklistControllerTest {

    
    private class DepFieldFound {
        String objName;
        String depFieldApi;
        String controllingSelection; 
    }

    private static DepFieldFound findAnyDependentPicklist() {
        Map<String, Schema.SObjectType> gd = Schema.getGlobalDescribe();

        for (String objName : gd.keySet()) {
            Schema.SObjectType sType = gd.get(objName);
            if (sType == null) continue;

            Schema.DescribeSObjectResult dsr = sType.getDescribe();
            Map<String, Schema.SObjectField> fmap = dsr.fields.getMap();

            for (String fApi : fmap.keySet()) {
                Schema.DescribeFieldResult dfr = fmap.get(fApi).getDescribe();

                if (!dfr.isDependentPicklist()) continue;

                
                Schema.SObjectField ctrlToken = dfr.getController();
                if (ctrlToken == null) continue;

                Schema.DescribeFieldResult ctrlDfr = ctrlToken.getDescribe();

                
                List<Schema.PicklistEntry> ctrls = ctrlDfr.getPicklistValues();
                String chosen = null;
                for (Schema.PicklistEntry pe : ctrls) {
                    if (pe.isActive()) { chosen = pe.getValue(); break; }
                }
                if (chosen == null) continue;

                DepFieldFound found = new DepFieldFound();
                found.objName = objName;
                found.depFieldApi = fApi;
                found.controllingSelection = chosen; 
                return found;
            }
        }
        return null;
    }

    
    @IsTest
    static void testGetDependentPicklistOptions_EarlyReturns_AndNonDependent() {

       
        System.assertEquals(
            0,
            DependentPicklistController.getDependentPicklistOptions(null, null, null).size()
        );

        
        System.assertEquals(
            0,
            DependentPicklistController.getDependentPicklistOptions('NoSuchObject__c', 'Nope__c', 'X').size()
        );

        
        System.assertEquals(
            0,
            DependentPicklistController.getDependentPicklistOptions('Case', 'NoSuchField__c', 'X').size()
        );

        
        List<String> statusLabels =
            DependentPicklistController.getDependentPicklistOptions('Case', 'Status', 'Anything');
        System.assert(statusLabels.size() > 0, 'Should return Case.Status labels (non-dependent path)');
    }

    @IsTest
    static void testGetDependentPicklistOptions_DependentBranch_Dynamic() {

        DepFieldFound dep = findAnyDependentPicklist();

        
        System.assertNotEquals(null, dep, 'No dependent picklist found in org schema.');

        
        System.assertEquals(
            0,
            DependentPicklistController.getDependentPicklistOptions(dep.objName, dep.depFieldApi, '___NOT_A_VALUE___').size()
        );
        System.assertEquals(
            0,
            DependentPicklistController.getDependentPicklistOptions(dep.objName, dep.depFieldApi, null).size()
        );

       
        List<String> deps =
            DependentPicklistController.getDependentPicklistOptions(dep.objName, dep.depFieldApi, dep.controllingSelection);

        
        System.assertNotEquals(null, deps, 'Should return a list (possibly empty) for dependent picklist');
    }

    @IsTest
    static void testGetPicklistValues_AllPaths() {

        
        System.assertEquals(
            0,
            DependentPicklistController.getPicklistValues('NoSuchObject__c', 'Nope__c').size()
        );

        
        System.assertEquals(
            0,
            DependentPicklistController.getPicklistValues('Case', 'NoSuchField__c').size()
        );

        
        List<String> pr = DependentPicklistController.getPicklistValues('Case', 'Priority');
        System.assert(pr.size() > 0, 'Should return Case.Priority labels');
    }
}