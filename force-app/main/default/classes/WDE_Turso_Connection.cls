/**
 * Read-only Salesforce Connect adapter for Turso SQL-over-HTTP v2.
 * Schema: docs/wde-turso-schema.sql. Credentials are never passed in Apex.
 * Unsupported SOQL filters fail closed. Filtering and pagination run in Turso.
 */
global with sharing class WDE_Turso_Connection extends DataSource.Connection {
    private static final String TABLE_NAME = 'WDE_Transcript_Chunk';
    private static final String ENDPOINT = 'callout:WDE_Turso/v2/pipeline';
    private static final Integer MAX_BATCH = 200;

    global WDE_Turso_Connection(DataSource.ConnectionParams params) { }

    global override List<DataSource.Table> sync() {
        List<DataSource.Column> cols = new List<DataSource.Column>();
        cols.add(DataSource.Column.text('ExternalId', 255));
        DataSource.Column displayUrl = DataSource.Column.url('DisplayUrl');
        displayUrl.sortable = false;
        displayUrl.filterable = false;
        cols.add(displayUrl);
        cols.add(DataSource.Column.text('Name', 255));
        cols.add(DataSource.Column.text('SourceId', 255));
        cols.add(DataSource.Column.integer('ChunkIndex', 9));
        DataSource.Column content = DataSource.Column.textarea('Content');
        content.sortable = false;
        content.filterable = false;
        cols.add(content);
        return new List<DataSource.Table>{
            DataSource.Table.get(TABLE_NAME, 'Name', cols)
        };
    }

    global override DataSource.TableResult query(DataSource.QueryContext context) {
        try {
            if (context == null || context.tableSelection == null ||
                context.tableSelection.tableSelected != TABLE_NAME) {
                throw new TursoAdapterException('Unknown Turso table');
            }
            Integer pageSize = context.maxResults;
            if (pageSize == null || pageSize < 1) pageSize = 100;
            if (pageSize > MAX_BATCH) {
                throw new TursoAdapterException('SOQL batch exceeds adapter limit of 200');
            }
            Integer pageOffset = context.offset == null ? 0 : context.offset;
            if (pageOffset < 0) throw new TursoAdapterException('Negative offset');

            List<Object> args = new List<Object>();
            String sql = 'SELECT id, source_id, chunk_index, content FROM wde_transcript_chunks';
            DataSource.Filter filter = context.tableSelection.filter;
            if (filter != null) sql += ' WHERE ' + filterSql(filter, args);

            sql += orderSql(context.tableSelection.order);
            sql += ' LIMIT ? OFFSET ?';
            args.add(pageSize);
            args.add(pageOffset);
            List<Map<String, Object>> rows = runQuery(sql, args);
            return DataSource.TableResult.get(true, null, TABLE_NAME, rows);
        } catch (Exception ex) {
            // Never leak a request body or credentials to the Salesforce UI.
            return DataSource.TableResult.error('Turso adapter: ' + ex.getMessage());
        }
    }

    private static String orderSql(List<DataSource.Order> orders) {
        List<String> terms = new List<String>();
        if (orders != null) {
            for (DataSource.Order o : orders) {
                if (o == null) continue;
                String col = sqlColumn(o.columnName);
                if (col == null) throw new TursoAdapterException('Unsupported sort field');
                String direction = o.direction == DataSource.OrderDirection.DESCENDING ?
                    ' DESC' : ' ASC';
                terms.add(col + direction);
            }
        }
        terms.add('id ASC');
        return ' ORDER BY ' + String.join(terms, ', ');
    }

    private static String sqlColumn(String fieldName) {
        if (fieldName == 'ExternalId') return 'id';
        if (fieldName == 'Name') return '(\'Chunk \' || id)';
        if (fieldName == 'SourceId') return 'source_id';
        if (fieldName == 'ChunkIndex') return 'chunk_index';
        return null;
    }

    @TestVisible
    private static String filterSql(DataSource.Filter f, List<Object> args) {
        if (f == null) throw new TursoAdapterException('Null filter');
        if (f.type == DataSource.FilterType.AND_ ||
            f.type == DataSource.FilterType.OR_) {
            if (f.subfilters == null || f.subfilters.isEmpty()) {
                throw new TursoAdapterException('Empty compound filter');
            }
            List<String> parts = new List<String>();
            for (DataSource.Filter child : f.subfilters) {
                parts.add('(' + filterSql(child, args) + ')');
            }
            return '(' + String.join(parts,
                f.type == DataSource.FilterType.AND_ ? ' AND ' : ' OR ') + ')';
        }
        if (f.type == DataSource.FilterType.NOT_) {
            if (f.subfilters == null || f.subfilters.size() != 1) {
                throw new TursoAdapterException('Invalid NOT filter');
            }
            return 'NOT (' + filterSql(f.subfilters[0], args) + ')';
        }
        String col = sqlColumn(f.columnName);
        if (col == null) throw new TursoAdapterException('Unsupported filter field');
        String operatorSql;
        if (f.type == DataSource.FilterType.EQUALS) operatorSql = ' = ';
        else if (f.type == DataSource.FilterType.NOT_EQUALS) operatorSql = ' != ';
        else if (f.type == DataSource.FilterType.GREATER_THAN) operatorSql = ' > ';
        else if (f.type == DataSource.FilterType.GREATER_THAN_OR_EQUAL_TO) operatorSql = ' >= ';
        else if (f.type == DataSource.FilterType.LESS_THAN) operatorSql = ' < ';
        else if (f.type == DataSource.FilterType.LESS_THAN_OR_EQUAL_TO) operatorSql = ' <= ';
        else throw new TursoAdapterException('Unsupported filter operator');
        if (f.columnValue == null) throw new TursoAdapterException('Null filter not supported');
        args.add(f.columnValue);
        return col + operatorSql + '?';
    }

    @TestVisible
    private static List<Map<String, Object>> runQuery(String sql, List<Object> args) {
        List<Object> binds = new List<Object>();
        for (Object val : args) {
            String kind = (val instanceof Integer || val instanceof Long || val instanceof Decimal)
                ? 'integer' : 'text';
            binds.add(new Map<String, Object>{
                'type' => kind,
                'value' => String.valueOf(val)
            });
        }
        Map<String, Object> payload = new Map<String, Object>{
            'requests' => new List<Object>{
                new Map<String, Object>{
                    'type' => 'execute',
                    'stmt' => new Map<String, Object>{'sql' => sql, 'args' => binds}
                },
                new Map<String, Object>{'type' => 'close'}
            }
        };

        HttpRequest req = new HttpRequest();
        req.setEndpoint(ENDPOINT);
        req.setMethod('POST');
        req.setTimeout(15000);
        req.setHeader('Content-Type', 'application/json');
        req.setBody(JSON.serialize(payload));
        HttpResponse res = new Http().send(req);
        if (res.getStatusCode() != 200) {
            throw new TursoAdapterException('HTTP ' + res.getStatusCode());
        }
        return parseRows(res.getBody());
    }

    @TestVisible
    private static List<Map<String, Object>> parseRows(String jsonBody) {
        Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(jsonBody);
        if (body == null || !(body.get('results') instanceof List<Object>)) {
            throw new TursoAdapterException('Malformed Turso response');
        }
        List<Object> results = (List<Object>) body.get('results');
        if (results.isEmpty()) throw new TursoAdapterException('Missing execution result');
        Map<String, Object> first = (Map<String, Object>) results[0];
        if (first.get('type') != 'ok') {
            throw new TursoAdapterException('Turso SQL execution failed');
        }
        Map<String, Object> response = (Map<String, Object>) first.get('response');
        if (response == null || !(response.get('result') instanceof Map<String, Object>)) {
            throw new TursoAdapterException('Missing query result');
        }
        Map<String, Object> data = (Map<String, Object>) response.get('result');
        List<Object> rawRows = (List<Object>) data.get('rows');
        if (rawRows == null) throw new TursoAdapterException('Missing row data');
        List<Map<String, Object>> out = new List<Map<String, Object>>();
        for (Object rowObj : rawRows) {
            List<Object> cells = (List<Object>) rowObj;
            if (cells == null || cells.size() != 4) {
                throw new TursoAdapterException('Unexpected Turso row shape');
            }
            String id = cell(cells[0]);
            String source = cell(cells[1]);
            String indexText = cell(cells[2]);
            String content = cell(cells[3]);
            if (String.isBlank(id) || content == null || content.length() > 32000) {
                throw new TursoAdapterException('Invalid transcript chunk');
            }
            out.add(new Map<String, Object>{
                'ExternalId' => id,
                'DisplayUrl' => 'https://app.turso.tech/',
                'Name' => 'Chunk ' + id,
                'SourceId' => source,
                'ChunkIndex' => indexText == null ? null : Decimal.valueOf(indexText),
                'Content' => content
            });
        }
        return out;
    }

    private static String cell(Object o) {
        if (o == null) return null;
        Map<String, Object> value = (Map<String, Object>) o;
        if (value.get('type') == 'null') return null;
        return value.get('value') == null ? null : String.valueOf(value.get('value'));
    }

    public class TursoAdapterException extends Exception {}
}
