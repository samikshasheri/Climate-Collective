public class DomainAutoFillHandler {

    public static void populateDomains(List<Role__c> roles) {

        Set<String> allDomain3Values = new Set<String>();

        for (Role__c r : roles) {
            if (String.isBlank(r.Domain_3__c)) {
                continue;
            }

            for (String val : r.Domain_3__c.split(';')) {
                String trimmed = val.trim();
                if (!String.isBlank(trimmed)) {
                    allDomain3Values.add(trimmed);
                }
            }
        }

        if (allDomain3Values.isEmpty()) {
            return;
        }

        List<Domain__c> domainMappings = [
            SELECT Domain_1__c, Domain_2__c, Domain_3__c
            FROM Domain__c
            WHERE Domain_3__c IN :allDomain3Values
        ];

        Map<String, Domain__c> d3ToRecord = new Map<String, Domain__c>();
        for (Domain__c d : domainMappings) {
            if (!String.isBlank(d.Domain_3__c)) {
                d3ToRecord.put(d.Domain_3__c.trim(), d);
            }
        }

        for (Role__c r : roles) {

            if (String.isBlank(r.Domain_3__c)) {
                continue;
            }

            Set<String> domain2Set = new Set<String>();
            Set<String> domain1Set = new Set<String>();

            for (String val : r.Domain_3__c.split(';')) {
                String key = val.trim();
                if (d3ToRecord.containsKey(key)) {
                    Domain__c mapRec = d3ToRecord.get(key);

                    if (!String.isBlank(mapRec.Domain_2__c)) {
                        domain2Set.add(mapRec.Domain_2__c.trim());
                    }
                    if (!String.isBlank(mapRec.Domain_1__c)) {
                        domain1Set.add(mapRec.Domain_1__c.trim());
                    }
                }
            }

            if (!domain2Set.isEmpty()) {
                r.Domain_2__c = String.join(new List<String>(domain2Set), ';');
            }
            if (!domain1Set.isEmpty()) {
                r.Domain_1__c = String.join(new List<String>(domain1Set), ';');
            }
        }
    }
}