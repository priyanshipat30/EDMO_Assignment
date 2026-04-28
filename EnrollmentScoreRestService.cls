@RestResource(urlMapping='/enrollment-scores/')
global class EnrollmentScoreRestService {
    @HttpPost
    global static EnrollmentScoreResponse createScores() {
        EnrollmentScoreResponse response = new EnrollmentScoreResponse();

        try {
            // Parse request body
            RestRequest req = RestContext.request;
            EnrollmentScoreRequest requestBody =
                (EnrollmentScoreRequest) JSON.deserialize(
                    req.requestBody.toString(),
                    EnrollmentScoreRequest.class
                );

            if (requestBody == null || requestBody.scores == null) {
                response.success = false;
                response.message = 'Invalid request body';
                return response;
            }

            // Collect unique emails
            Set<String> emails = new Set<String>();
            for (ScorePayload sp : requestBody.scores) {
                if (String.isNotBlank(sp.contactEmail)) {
                    emails.add(sp.contactEmail.toLowerCase());
                }
            }

            // Query Contacts in bulk
            Map<String, Id> emailToContactId = new Map<String, Id>();
            for (Contact c : [
                SELECT Id, Email
                FROM Contact
                WHERE Email IN :emails
            ]) {
                emailToContactId.put(c.Email.toLowerCase(), c.Id);
            }

            List<Enrollment_Score__c> recordsToInsert = new List<Enrollment_Score__c>();
            Map<Integer, Enrollment_Score__c> indexToRecord = new Map<Integer, Enrollment_Score__c>();

            Integer index = 0;
            for (ScorePayload sp : requestBody.scores) {
                EnrollmentScoreResult r = new EnrollmentScoreResult();
                r.contactEmail = sp.contactEmail;

                if (!emailToContactId.containsKey(sp.contactEmail.toLowerCase())) {
                    r.success = false;
                    r.message = 'Contact not found for email';
                    response.results.add(r);
                } else {
                    Enrollment_Score__c es = new Enrollment_Score__c(
                        Contact__c = emailToContactId.get(sp.contactEmail.toLowerCase()),
                        Score__c = sp.score,
                        Recommended_Action__c = sp.recommendedAction,
                        Source_System__c = sp.sourceSystem,
                        Scored_At__c = sp.scoredAt
                    );

                    recordsToInsert.add(es);
                    indexToRecord.put(index, es);

                    r.success = true;
                    r.message = 'Pending insert';
                    response.results.add(r);
                }
                index++;
            }

            // Insert with partial success
            if (!recordsToInsert.isEmpty()) {
                Database.SaveResult[] saveResults =
                    Database.insert(recordsToInsert, false);

                Integer insertIndex = 0;
                for (Database.SaveResult sr : saveResults) {
                    if (!sr.isSuccess()) {
                        EnrollmentScoreResult failureResult =
                            response.results[insertIndex];
                        failureResult.success = false;
                        failureResult.message = sr.getErrors()[0].getMessage();
                    }
                    insertIndex++;
                }
            }

            response.success = true;
            response.message = 'Processing complete';
        } catch (Exception e) {
            response.success = false;
            response.message = e.getMessage();
        }

        return response;
    }

    /*
     * Request & Response Wrapper Classes
     */

    global class EnrollmentScoreRequest {
        public List<ScorePayload> scores;
    }

    global class ScorePayload {
        public String contactEmail;
        public Integer score;
        public String recommendedAction;
        public String sourceSystem;
        public Datetime scoredAt;
    }

    global class EnrollmentScoreResponse {
        public Boolean success;
        public String message;
        public List<EnrollmentScoreResult> results = new List<EnrollmentScoreResult>();
    }

    global class EnrollmentScoreResult {
        public String contactEmail;
        public Boolean success;
        public String message;
    }


}