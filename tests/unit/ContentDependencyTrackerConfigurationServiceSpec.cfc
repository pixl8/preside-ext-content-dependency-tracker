component extends="testbox.system.BaseSpec" {

	function run() {
		describe( "getScanPageSize()", function() {
			it( "returns the configured positive integer page size", function() {
				var service = _getService( scanPageSize="250" );

				expect( service.getScanPageSize() ).toBe( 250 );
			} );

			it( "casts a numeric string page size to an integer", function() {
				var service = _getService( scanPageSize="42.9" );

				expect( service.getScanPageSize() ).toBe( 42 );
			} );

			it( "defaults to 1000 when the setting is empty", function() {
				var service = _getService( scanPageSize="" );

				expect( service.getScanPageSize() ).toBe( 1000 );
			} );

			it( "defaults to 1000 when the setting is not numeric", function() {
				var service = _getService( scanPageSize="lots" );

				expect( service.getScanPageSize() ).toBe( 1000 );
			} );

			it( "defaults to 1000 when the setting is zero or negative", function() {
				expect( _getService( scanPageSize="0" ).getScanPageSize() ).toBe( 1000 );
				expect( _getService( scanPageSize="-5" ).getScanPageSize() ).toBe( 1000 );
			} );
		} );
	}

	private any function _getService( string scanPageSize="" ) {
		var service = CreateObject( "component", "contentdependencytracker.services.ContentDependencyTrackerConfigurationService" ).init(
			settings = {}
		);

		prepareMock( service );
		service.$( "$getPresideSetting" )
			.$args( "content-dependency-tracker", "scan_page_size" )
			.$results( arguments.scanPageSize );

		return service;
	}

}
