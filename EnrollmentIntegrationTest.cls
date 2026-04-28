@IsTest
public class EnrollmentIntegrationTest {

    
    @TestSetup
    static void setupData() {
        List<Contact> contacts = new List<Contact>{
            new Contact(FirstName = 'Jane', LastName = 'Doe', Email = 'jane.doe@example.com'),
            new Contact(FirstName = 'John', LastName = 'Smith', Email = 'john.smith@example.com'),
            new Contact(FirstName = 'Alice', LastName = 'Brown', Email = 'alice.brown@example.com'),
            new Contact(FirstName = 'Bob', LastName = 'Green', Email = 'bob.green@example.com'),
            new Contact(FirstName = 'Carol', LastName = 'White', Email = 'carol.white@example.com')
        };
        insert contacts;
    }

    @IsTest
    static void testRestApiPositiveCase() {

        Test.startTest();

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.httpMethod = 'POST';
        req.requestUri = '/services/apexrest/enrollment-scores/';
        req.requestBody = Blob.valueOf(
            '{"scores":[{' +
            '"contactEmail":"jane.doe@example.com",' +
            '"score":85,' +
            '"recommendedAction":"Schedule Call",' +
            '"sourceSystem":"EDMO Bot v2",' +
            '"scoredAt":"2026-03-10T10:30:00Z"' +
            '}]}'
        );

        RestContext.request = req;
        RestContext.response = res;

        EnrollmentScoreRestService.createScores();

        Test.stopTest();

        Enrollment_Score__c es = [
            SELECT Score__c, Recommended_Action__c
            FROM Enrollment_Score__c
            LIMIT 1
        ];

        System.assertEquals(85, es.Score__c);
        System.assertEquals('Schedule Call', es.Recommended_Action__c);
    }

    
    @IsTest
    static void testRestApiEmailNotFound() {

        Test.startTest();

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.httpMethod = 'POST';
        req.requestUri = '/services/apexrest/enrollment-scores/';
        req.requestBody = Blob.valueOf(
            '{"scores":[{' +
            '"contactEmail":"unknown@example.com",' +
            '"score":50,' +
            '"recommendedAction":"Send Info Pack",' +
            '"sourceSystem":"EDMO Bot v2",' +
            '"scoredAt":"2026-03-10T10:31:00Z"' +
            '}]}'
        );

        RestContext.request = req;
        RestContext.response = res;

        EnrollmentScoreRestService.createScores();

        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Enrollment_Score__c]);
    }

    /* --------------------------------------------------------
       REST API: Bulk Case (5+ records, partial failure)
    ---------------------------------------------------------*/
    @IsTest
    static void testRestApiBulkCase() {

        Test.startTest();

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.httpMethod = 'POST';
        req.requestUri = '/services/apexrest/enrollment-scores/';
        req.requestBody = Blob.valueOf(
            '{"scores":[' +
            '{"contactEmail":"jane.doe@example.com","score":90,"recommendedAction":"Mark Hot Lead","sourceSystem":"EDMO Bot v2","scoredAt":"2026-03-10T10:00:00Z"},' +
            '{"contactEmail":"john.smith@example.com","score":60,"recommendedAction":"Send Info Pack","sourceSystem":"EDMO Bot v2","scoredAt":"2026-03-10T10:01:00Z"},' +
            '{"contactEmail":"alice.brown@example.com","score":30,"recommendedAction":"Assign Counselor","sourceSystem":"EDMO Bot v2","scoredAt":"2026-03-10T10:02:00Z"},' +
            '{"contactEmail":"bob.green@example.com","score":75,"recommendedAction":"Schedule Call","sourceSystem":"EDMO Bot v2","scoredAt":"2026-03-10T10:03:00Z"},' +
            '{"contactEmail":"notfound@example.com","score":40,"recommendedAction":"Send Info Pack","sourceSystem":"EDMO Bot v2","scoredAt":"2026-03-10T10:04:00Z"}' +
            ']}'
        );

        RestContext.request = req;
        RestContext.response = res;

        EnrollmentScoreRestService.createScores();

        Test.stopTest();

        System.assertEquals(4, [SELECT COUNT() FROM Enrollment_Score__c]);
    }

    /* --------------------------------------------------------
       Trigger Test: Priority Logic + Latest Score Wins
    ---------------------------------------------------------*/
    @IsTest
    static void testTriggerPriorityAndLatestWins() {

        Contact c = [SELECT Id FROM Contact WHERE Email = 'jane.doe@example.com' LIMIT 1];

        Enrollment_Score__c olderScore = new Enrollment_Score__c(
            Contact__c = c.Id,
            Score__c = 45,
            Recommended_Action__c = 'Send Info Pack',
            Source_System__c = 'EDMO Bot v2',
            Scored_At__c = Datetime.newInstance(2026, 3, 10, 10, 0, 0)
        );

        Enrollment_Score__c latestScore = new Enrollment_Score__c(
            Contact__c = c.Id,
            Score__c = 88,
            Recommended_Action__c = 'Mark Hot Lead',
            Source_System__c = 'EDMO Bot v2',
            Scored_At__c = Datetime.newInstance(2026, 3, 10, 11, 0, 0)
        );

        Test.startTest();
        insert new List<Enrollment_Score__c>{olderScore, latestScore};
        Test.stopTest();

        Contact updated = [
            SELECT Enrollment_Priority__c
            FROM Contact
            WHERE Id = :c.Id
        ];

        System.assertEquals(
            'Hot',
            updated.Enrollment_Priority__c,
            'Latest score should determine priority'
        );
    }
}