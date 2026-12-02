extends Node
class_name PrefabDatabaseDatabase

# This class acts as a central repository/service locator for prefabs, similar to its Unity counterpart.
@export var databases: Array = [] # Replicating [SerializeField]
static var instances: PrefabDatabaseDatabase = null

static func get_database(name: String) -> PrefabDatabase:
    for database in instances.databases:
        if (database.name == name):
            return database

    return null