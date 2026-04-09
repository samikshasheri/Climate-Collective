public class AccountDomainAutoFillHandler {

    public static void populateDomains(List<Account> accounts) {

        // Collect all Domain_3 values across all records
        /*Set<String> allDomain3Values = new Set<String>();
        for (Account a : accounts) {
            if (String.isBlank(a.Domain_3__c)) continue;

            for (String val : a.Domain_3__c.split(';')) {
                String trimmed = val.trim();
                if (!String.isBlank(trimmed)) {
                    allDomain3Values.add(trimmed);
                }
            }
        }
        
        System.debug('account blank ' + allDomain3Values);

        if (allDomain3Values.isEmpty()) return;

        // Single SOQL query for all Domain_3 values (bulkified)
        List<Domain__c> domainMappings = [
            SELECT Domain_1__c, Domain_2__c, Domain_3__c
            FROM Domain__c
            WHERE Domain_3__c IN :allDomain3Values
        ];

        // Build lookup map → Domain_3 value : Domain__c record
        Map<String, Domain__c> d3ToRecord = new Map<String, Domain__c>();
        for (Domain__c d : domainMappings) {
            if (!String.isBlank(d.Domain_3__c)) {
                d3ToRecord.put(d.Domain_3__c.trim(), d);
            }
        }
        
        System.debug('before mapping ' + d3ToRecord);

        // Loop each Account and populate Domain_1 & Domain_2
        for (Account a : accounts) {
            if (String.isBlank(a.Domain_3__c)) continue;

            Set<String> domain2Set = new Set<String>();
            Set<String> domain1Set = new Set<String>();

            for (String val : a.Domain_3__c.split(';')) {
                String key = val.trim();
                System.debug('trimed value ' + key);
                if (d3ToRecord.containsKey(key)) {
                    Domain__c mapRec = d3ToRecord.get(key);
                    if (!String.isBlank(mapRec.Domain_2__c)) {
                        domain2Set.add(mapRec.Domain_2__c.trim());
                    }
                    System.debug('domain2 trim ' + domain2Set);
                    if (!String.isBlank(mapRec.Domain_1__c)) {
                        domain1Set.add(mapRec.Domain_1__c.trim());
                    }
                    System.debug('domain1 trim ' + domain1Set);
                }
            }

            if (!domain2Set.isEmpty()) {
                a.Domain_2__c = String.join(new List<String>(domain2Set), ';');
            }
            if (!domain1Set.isEmpty()) {
                a.Domain_1__c = String.join(new List<String>(domain1Set), ';');
            }
        }*/
    }
}