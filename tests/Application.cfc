component {

	this.name = "Content Dependency Tracker Test Suite";

	this.mappings[ "/tests"                    ] = ExpandPath( "/" );
	this.mappings[ "/testbox"                  ] = ExpandPath( "/testbox" );
	this.mappings[ "/contentdependencytracker" ] = ExpandPath( "../" );

	setting requesttimeout=60000;

}
