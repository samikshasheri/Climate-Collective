@isTest
public class FinaldomainvaluesTest {
    
    @isTest
    static void testBasicConversion() {
        Finaldomainvalues.InputWrapper input = new Finaldomainvalues.InputWrapper();
        input.input1 = 'apple,banana,cherry';
        input.input2 = 'dog,cat,bird';
        
        List<Finaldomainvalues.InputWrapper> requests = new List<Finaldomainvalues.InputWrapper>{ input };
        
        Test.startTest();
        List<Finaldomainvalues.OutputWrapper> results = Finaldomainvalues.convertCommaToSemicolon(requests);
        Test.stopTest();
        
        System.assertNotEquals(null, results, 'Results should not be null');
        System.assertEquals(1, results.size(), 'Should return one result');
        
        System.assert(results[0].output1.contains(';'), 'Output1 should contain semicolons');
        System.assert(results[0].output2.contains(';'), 'Output2 should contain semicolons');
        
        System.assert(results[0].output1.contains('apple'), 'Output1 should contain apple');
        System.assert(results[0].output1.contains('banana'), 'Output1 should contain banana');
        System.assert(results[0].output1.contains('cherry'), 'Output1 should contain cherry');
    }
    
    @isTest
    static void testDuplicateRemoval() {
        Finaldomainvalues.InputWrapper input = new Finaldomainvalues.InputWrapper();
        input.input1 = 'apple,banana,apple,cherry,banana';
        input.input2 = 'dog,cat,dog,bird,cat';
        
        List<Finaldomainvalues.InputWrapper> requests = new List<Finaldomainvalues.InputWrapper>{ input };
        
        Test.startTest();
        List<Finaldomainvalues.OutputWrapper> results = Finaldomainvalues.convertCommaToSemicolon(requests);
        Test.stopTest();
        
        System.assertNotEquals(null, results, 'Results should not be null');
        
        List<String> output1Values = results[0].output1.split(';');
        List<String> output2Values = results[0].output2.split(';');
        
        Set<String> uniqueOutput1 = new Set<String>(output1Values);
        Set<String> uniqueOutput2 = new Set<String>(output2Values);
        
        System.assertEquals(uniqueOutput1.size(), output1Values.size(), 'Output1 should have no duplicates');
        System.assertEquals(uniqueOutput2.size(), output2Values.size(), 'Output2 should have no duplicates');
    }
    
    @isTest
    static void testNullInputs() {
        Finaldomainvalues.InputWrapper input = new Finaldomainvalues.InputWrapper();
        input.input1 = null;
        input.input2 = null;
        
        List<Finaldomainvalues.InputWrapper> requests = new List<Finaldomainvalues.InputWrapper>{ input };
        
        Test.startTest();
        List<Finaldomainvalues.OutputWrapper> results = Finaldomainvalues.convertCommaToSemicolon(requests);
        Test.stopTest();
        
        System.assertNotEquals(null, results, 'Results should not be null');
        System.assertEquals('', results[0].output1, 'Output1 should be empty string for null input');
        System.assertEquals('', results[0].output2, 'Output2 should be empty string for null input');
    }
    
    @isTest
    static void testBlankInputs() {
        Finaldomainvalues.InputWrapper input = new Finaldomainvalues.InputWrapper();
        input.input1 = '';
        input.input2 = '   ';
        
        List<Finaldomainvalues.InputWrapper> requests = new List<Finaldomainvalues.InputWrapper>{ input };
        
        Test.startTest();
        List<Finaldomainvalues.OutputWrapper> results = Finaldomainvalues.convertCommaToSemicolon(requests);
        Test.stopTest();
        
        System.assertNotEquals(null, results, 'Results should not be null');
        System.assertEquals('', results[0].output1, 'Output1 should be empty for blank input');
        System.assertEquals('', results[0].output2, 'Output2 should be empty for whitespace input');
    }
    
    @isTest
    static void testBracketWrappedInputs() {
        Finaldomainvalues.InputWrapper input = new Finaldomainvalues.InputWrapper();
        input.input1 = '[apple,banana,cherry]';
        input.input2 = '[dog,cat,bird]';
        
        List<Finaldomainvalues.InputWrapper> requests = new List<Finaldomainvalues.InputWrapper>{ input };
        
        Test.startTest();
        List<Finaldomainvalues.OutputWrapper> results = Finaldomainvalues.convertCommaToSemicolon(requests);
        Test.stopTest();
        
        System.assertNotEquals(null, results, 'Results should not be null');
        System.assert(!results[0].output1.contains('['), 'Output1 should not contain [');
        System.assert(!results[0].output1.contains(']'), 'Output1 should not contain ]');
        System.assert(!results[0].output2.contains('['), 'Output2 should not contain [');
        System.assert(!results[0].output2.contains(']'), 'Output2 should not contain ]');
    }
    
    @isTest
    static void testWhitespaceTrimming() {
        Finaldomainvalues.InputWrapper input = new Finaldomainvalues.InputWrapper();
        input.input1 = ' apple , banana , cherry ';
        input.input2 = ' dog , cat , bird ';
        
        List<Finaldomainvalues.InputWrapper> requests = new List<Finaldomainvalues.InputWrapper>{ input };
        
        Test.startTest();
        List<Finaldomainvalues.OutputWrapper> results = Finaldomainvalues.convertCommaToSemicolon(requests);
        Test.stopTest();
        
        System.assertNotEquals(null, results, 'Results should not be null');
        System.assert(results[0].output1.contains('apple'), 'Trimmed value apple should be present');
        System.assert(!results[0].output1.contains(' apple'), 'Leading space should be trimmed');
    }
    
    @isTest
    static void testSingleValue() {
        Finaldomainvalues.InputWrapper input = new Finaldomainvalues.InputWrapper();
        input.input1 = 'apple';
        input.input2 = 'dog';
        
        List<Finaldomainvalues.InputWrapper> requests = new List<Finaldomainvalues.InputWrapper>{ input };
        
        Test.startTest();
        List<Finaldomainvalues.OutputWrapper> results = Finaldomainvalues.convertCommaToSemicolon(requests);
        Test.stopTest();
        
        System.assertNotEquals(null, results, 'Results should not be null');
        System.assertEquals('apple', results[0].output1, 'Single value output1 should match');
        System.assertEquals('dog', results[0].output2, 'Single value output2 should match');
    }
    
    @isTest
    static void testBulkRequests() {
        List<Finaldomainvalues.InputWrapper> requests = new List<Finaldomainvalues.InputWrapper>();
        
        for (Integer i = 0; i < 10; i++) {
            Finaldomainvalues.InputWrapper input = new Finaldomainvalues.InputWrapper();
            input.input1 = 'val' + i + ',val' + (i + 1) + ',val' + i; // intentional duplicate
            input.input2 = 'item' + i + ',item' + (i + 1);
            requests.add(input);
        }
        
        Test.startTest();
        List<Finaldomainvalues.OutputWrapper> results = Finaldomainvalues.convertCommaToSemicolon(requests);
        Test.stopTest();
        
        System.assertEquals(10, results.size(), 'Should return 10 results for 10 requests');
        for (Finaldomainvalues.OutputWrapper res : results) {
            System.assertNotEquals(null, res.output1, 'Each output1 should not be null');
            System.assertNotEquals(null, res.output2, 'Each output2 should not be null');
        }
    }
    
    @isTest
    static void testAllDuplicates() {
        Finaldomainvalues.InputWrapper input = new Finaldomainvalues.InputWrapper();
        input.input1 = 'apple,apple,apple';
        input.input2 = 'dog,dog,dog';
        
        List<Finaldomainvalues.InputWrapper> requests = new List<Finaldomainvalues.InputWrapper>{ input };
        
        Test.startTest();
        List<Finaldomainvalues.OutputWrapper> results = Finaldomainvalues.convertCommaToSemicolon(requests);
        Test.stopTest();
        
        System.assertEquals('apple', results[0].output1, 'All duplicates should reduce to single value');
        System.assertEquals('dog', results[0].output2, 'All duplicates should reduce to single value');
    }
}