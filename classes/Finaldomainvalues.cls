public with sharing class Finaldomainvalues {
    
    public class InputWrapper {
        @InvocableVariable(required=true)
        public String input1;
        
        @InvocableVariable(required=true)
        public String input2;
    }
    
    public class OutputWrapper {
        @InvocableVariable
        public String output1;
        
        @InvocableVariable
        public String output2;
    }
    
    @InvocableMethod(label='Convert Comma to Semicolon' description='Converts comma-separated strings to semicolon-separated strings and removes duplicates')
    public static List<OutputWrapper> convertCommaToSemicolon(List<InputWrapper> requests) {
        List<OutputWrapper> results = new List<OutputWrapper>();
        
        for (InputWrapper req : requests) {
            OutputWrapper res = new OutputWrapper();

            

            String cleanInput1 = req.input1 != null ? req.input1.replace('[', '').replace(']', '') : '';
            String cleanInput2 = req.input2 != null ? req.input2.replace('[', '').replace(']', '') : '';

            res.output1 = processInput(cleanInput1);
            res.output2 = processInput(cleanInput2);
            
            
            results.add(res);
        }
        
        return results;
    }
    
    private static String processInput(String input){
        if (String.isBlank(input)) {
            return '';
        }

        Set<String> uniqueValues = new Set<String>();
        for (String value : input.split(',')) {
            value = value.trim();
            if (!String.isBlank(value)) {
                uniqueValues.add(value);
            }
        }

        
        return String.join(new List<String>(uniqueValues), ';');
    }
}