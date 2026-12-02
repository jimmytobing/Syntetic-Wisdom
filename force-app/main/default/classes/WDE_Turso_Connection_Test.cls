@IsTest
private class WDE_Turso_Connection_Test {
    private class PipelineMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            System.assertEquals('POST', req.getMethod());
            System.assertEquals('callout:WDE_Turso/v2/pipeline', req.getEndpoint());
            System.assert(req.getBody().contains('SELECT id, source_id, chunk_index, content'));
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setHeader('Content-Type', 'application/json');
            response.setBody('{"results":[{"type":"ok","response":{"type":"execute","result":{"cols":[],"rows":[' +
                '[{"type":"text","value":"chunk-001"},{"type":"text","value":"src-123"},' +
                '{"type":"integer","value":"0"},{"type":"text","value":"Teks uji"}]' +
                ']}}},{"type":"ok","response":{"type":"close"}}]}');
            return response;
        }
    }

    @IsTest static void providerAndSchema() {
        WDE_Turso_Provider provider = new WDE_Turso_Provider();
        System.assertEquals(1, provider.getCapabilities().size());
        System.assertEquals(DataSource.Capability.ROW_QUERY, provider.getCapabilities()[0]);
        System.assertEquals(1, provider.getAuthenticationCapabilities().size());
        WDE_Turso_Connection conn = new WDE_Turso_Connection(null);
        List<DataSource.Table> tables = conn.sync();
        System.assertEquals(1, tables.size());
        System.assertEquals('WDE_Transcript_Chunk', tables[0].name);
        System.assertEquals(6, tables[0].columns.size());
    }

    @IsTest static void parsesTursoTypedResponseAndCallout() {
        Test.setMock(HttpCalloutMock.class, new PipelineMock());
        Test.startTest();
        List<Map<String, Object>> rows = WDE_Turso_Connection.runQuery(
            'SELECT id, source_id, chunk_index, content FROM wde_transcript_chunks',
            new List<Object>{10, 0});
        Test.stopTest();
        System.assertEquals(1, rows.size());
        System.assertEquals('chunk-001', rows[0].get('ExternalId'));
        System.assertEquals('Teks uji', rows[0].get('Content'));
        System.assertEquals(Decimal.valueOf('0'), rows[0].get('ChunkIndex'));
    }

    @IsTest static void failsClosedOnMalformedResponses() {
        try {
            WDE_Turso_Connection.parseRows('{"results":[{"type":"error"}]}');
            System.assert(false, 'Expected Turso SQL error');
        } catch (WDE_Turso_Connection.TursoAdapterException ex) {
            System.assert(ex.getMessage().contains('failed'));
        }
    }
}
