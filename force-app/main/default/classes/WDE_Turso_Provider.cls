/**
 * Salesforce Connect custom adapter provider for Turso.
 * The ANONYMOUS mode is for the Salesforce external data source only:
 * the protected Turso Bearer token is injected by Named Credential WDE_Turso.
 */
global with sharing class WDE_Turso_Provider extends DataSource.Provider {
    override global List<DataSource.AuthenticationCapability> getAuthenticationCapabilities() {
        return new List<DataSource.AuthenticationCapability>{
            DataSource.AuthenticationCapability.ANONYMOUS
        };
    }

    override global List<DataSource.Capability> getCapabilities() {
        return new List<DataSource.Capability>{
            DataSource.Capability.ROW_QUERY
        };
    }

    override global DataSource.Connection getConnection(DataSource.ConnectionParams params) {
        return new WDE_Turso_Connection(params);
    }
}
