component extends="testbox.system.BaseSpec" {

	function run() {
		describe( "_getScanPageIds()", function() {
			it( "slices the flagged record ids for a delta scan page", function() {
				var service   = _getService( fullProcessing=false );
				var recordIds = [ "a", "b", "c", "d", "e" ];

				expect( service.getScanPageIds(
					  objectName = "page"
					, idField    = "id"
					, idSqlType  = "cf_sql_varchar"
					, pageSize   = 2
					, lastId     = ""
					, recordIds  = recordIds
					, pageStart  = 1
				) ).toBe( [ "a", "b" ] );

				expect( service.getScanPageIds(
					  objectName = "page"
					, idField    = "id"
					, idSqlType  = "cf_sql_varchar"
					, pageSize   = 2
					, lastId     = ""
					, recordIds  = recordIds
					, pageStart  = 3
				) ).toBe( [ "c", "d" ] );
			} );

			it( "returns a short final page when fewer delta records remain", function() {
				var service = _getService( fullProcessing=false );

				expect( service.getScanPageIds(
					  objectName = "page"
					, idField    = "id"
					, idSqlType  = "cf_sql_varchar"
					, pageSize   = 10
					, lastId     = ""
					, recordIds  = [ "a", "b", "c" ]
					, pageStart  = 2
				) ).toBe( [ "b", "c" ] );
			} );

			it( "returns an empty array when the delta page start is past the end", function() {
				var service = _getService( fullProcessing=false );

				expect( service.getScanPageIds(
					  objectName = "page"
					, idField    = "id"
					, idSqlType  = "cf_sql_varchar"
					, pageSize   = 10
					, lastId     = ""
					, recordIds  = [ "a", "b" ]
					, pageStart  = 3
				) ).toBe( [] );
			} );

			it( "returns keyset page ids from selectData during a full scan", function() {
				var service              = _getService( fullProcessing=true );
				var presideObjectService = createStub();
				var pageQuery            = QueryNew( "id", "varchar", [ [ "id-1" ], [ "id-2" ] ] );

				presideObjectService.$( "selectData", pageQuery );
				service.$( "$getPresideObjectService", presideObjectService );

				expect( service.getScanPageIds(
					  objectName = "page"
					, idField    = "id"
					, idSqlType  = "cf_sql_varchar"
					, pageSize   = 2
					, lastId     = ""
					, recordIds  = []
					, pageStart  = 1
				) ).toBe( [ "id-1", "id-2" ] );
			} );
		} );

		describe( "_advanceScanPage()", function() {
			it( "continues a delta scan while more flagged ids remain", function() {
				var service = _getService( fullProcessing=false );
				var logger  = createStub();

				logger.$( "warn" );

				expect( service.advanceScanPage(
					  pageIds    = [ "a", "b" ]
					, pageSize   = 2
					, lastId     = ""
					, pageStart  = 1
					, recordIds  = [ "a", "b", "c" ]
					, objectName = "page"
					, logger     = logger
				) ).toBeTrue();
			} );

			it( "stops a delta scan when the next page would start past the end", function() {
				var service = _getService( fullProcessing=false );
				var logger  = createStub();

				logger.$( "warn" );

				expect( service.advanceScanPage(
					  pageIds    = [ "a", "b" ]
					, pageSize   = 2
					, lastId     = ""
					, pageStart  = 1
					, recordIds  = [ "a", "b" ]
					, objectName = "page"
					, logger     = logger
				) ).toBeFalse();
			} );

			it( "stops a full scan when the page is shorter than the page size", function() {
				var service = _getService( fullProcessing=true );
				var logger  = createStub();

				logger.$( "warn" );

				expect( service.advanceScanPage(
					  pageIds    = [ "a" ]
					, pageSize   = 2
					, lastId     = ""
					, pageStart  = 1
					, recordIds  = []
					, objectName = "page"
					, logger     = logger
				) ).toBeFalse();
			} );

			it( "stops a full scan when the keyset does not move forward", function() {
				var service = _getService( fullProcessing=true );
				var logger  = createStub();

				logger.$( "warn" );

				expect( service.advanceScanPage(
					  pageIds    = [ "stuck-id", "stuck-id" ]
					, pageSize   = 2
					, lastId     = "stuck-id"
					, pageStart  = 1
					, recordIds  = []
					, objectName = "page"
					, logger     = logger
				) ).toBeFalse();

				expect( logger.$once( "warn" ) ).toBeTrue();
			} );

			it( "continues a full scan when the page is full and the keyset advanced", function() {
				var service = _getService( fullProcessing=true );
				var logger  = createStub();

				logger.$( "warn" );

				expect( service.advanceScanPage(
					  pageIds    = [ "id-1", "id-2" ]
					, pageSize   = 2
					, lastId     = "id-0"
					, pageStart  = 1
					, recordIds  = []
					, objectName = "page"
					, logger     = logger
				) ).toBeTrue();
			} );
		} );

		describe( "_getIdSqlType()", function() {
			it( "maps integer database types to cf_sql_bigint", function() {
				var service = _getService();

				_stubObjectProperty( service, { dbType="int" } );

				expect( service.getIdSqlType( objectName="page", idField="id" ) ).toBe( "cf_sql_bigint" );
			} );

			it( "maps non-integer database types to cf_sql_varchar", function() {
				var service = _getService();

				_stubObjectProperty( service, { dbType="varchar" } );

				expect( service.getIdSqlType( objectName="page", idField="id" ) ).toBe( "cf_sql_varchar" );
			} );

			it( "falls back to cf_sql_varchar when the property has no dbType", function() {
				var service = _getService();

				_stubObjectProperty( service, {} );

				expect( service.getIdSqlType( objectName="page", idField="id" ) ).toBe( "cf_sql_varchar" );
			} );

			it( "falls back to cf_sql_varchar when reading the property fails", function() {
				var service              = _getService();
				var presideObjectService = createStub();

				presideObjectService.$( "getObjectProperty" ).$throws( type="preside.object.not.found" );
				service.$( "$getPresideObjectService", presideObjectService );

				expect( service.getIdSqlType( objectName="missing", idField="id" ) ).toBe( "cf_sql_varchar" );
			} );
		} );

		describe( "_storeSoftRecordCacheEnabled()", function() {
			it( "always enables soft record caching for full and delta scans", function() {
				var service = _getService();

				service.storeSoftRecordCacheEnabled( true );
				expect( service.softCachingOnly() ).toBeTrue();
				expect( service.cacheAllRecords() ).toBeFalse();

				service.storeSoftRecordCacheEnabled( false );
				expect( service.softCachingOnly() ).toBeTrue();
				expect( service.cacheAllRecords() ).toBeFalse();
			} );
		} );
	}

	private any function _getService( boolean fullProcessing=false ) {
		var configuration = createStub();
		configuration.$( "getQueryTimeout", 0 );

		var service = CreateObject( "component", "contentdependencytracker.services.ContentDependencyTrackerService" ).init(
			  contentRecordDao = createStub()
			, dependencyDao    = createStub()
			, configuration    = configuration
		);

		prepareMock( service );

		makePublic( service, "_setFullProcessing"          , "setFullProcessing" );
		makePublic( service, "_getScanPageIds"             , "getScanPageIds" );
		makePublic( service, "_advanceScanPage"            , "advanceScanPage" );
		makePublic( service, "_getIdSqlType"               , "getIdSqlType" );
		makePublic( service, "_storeSoftRecordCacheEnabled", "storeSoftRecordCacheEnabled" );
		makePublic( service, "_softCachingOnly"            , "softCachingOnly" );
		makePublic( service, "_cacheAllRecords"            , "cacheAllRecords" );

		service.setFullProcessing( arguments.fullProcessing );

		return service;
	}

	private void function _stubObjectProperty( required any service, required struct prop ) {
		var presideObjectService = createStub();

		presideObjectService.$( "getObjectProperty", arguments.prop );
		arguments.service.$( "$getPresideObjectService", presideObjectService );
	}

}
