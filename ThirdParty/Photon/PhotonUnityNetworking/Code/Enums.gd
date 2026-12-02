extends RefCounted
# Photon.Pun enums converted to GDScript for a single-player Godot project.
# The network layer is omitted; these enums are kept for reference/API compatibility.

enum ConnectMethod {
	NOT_CALLED,
	CONNECT_TO_MASTER,
	CONNECT_TO_REGION,
	CONNECT_TO_BEST
}

enum PunLogLevel {
	ERRORS_ONLY,
	INFORMATIONAL,
	FULL
}

enum RpcTarget {
	ALL,
	OTHERS,
	MASTER_CLIENT,
	ALL_BUFFERED,
	OTHERS_BUFFERED,
	ALL_VIA_SERVER,
	ALL_BUFFERED_VIA_SERVER
}

enum ViewSynchronization {
	OFF,
	RELIABLE_DELTA_COMPRESSED,
	UNRELIABLE,
	UNRELIABLE_ON_CHANGE
}

enum OwnershipOption {
	FIXED,
	TAKEOVER,
	REQUEST
}

# Example utility function to convert ConnectMethod to a readable string.
func get_connect_method_string(method: ConnectMethod) -> String:
	match method:
		ConnectMethod.NOT_CALLED:
			return "NotCalled"
		ConnectMethod.CONNECT_TO_MASTER:
			return "ConnectToMaster"
		ConnectMethod.CONNECT_TO_REGION:
			return "ConnectToRegion"
		ConnectMethod.CONNECT_TO_BEST:
			return "ConnectToBest"
		_:
			return "Unknown"