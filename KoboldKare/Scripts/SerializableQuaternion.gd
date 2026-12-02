# Auto generated from Unity C# source code by Kobold Kare - Ported and Reemed #

## SerializableQuaternion ##
## Note: This class is only used internally for serialization and does not need external usage in Godot Engine 4 ##

class SerializableQuaternion:
    var x: float
    var y: float
    var z: float
    var w: float

    # Constructor (equivalent to C# struct constructor)
    func _init(x: float, y: float, z: float, w: float):
        self.x = x
        self.y = y
        self.z = z
        self.w = w

    # Called when the object is about to be serialized/deserialized by Godot Engine 4 #
    func to_dictionary() -> Dictionary:
        return {
            "x": "x",
            "y": "y",
            "z": "z",
            "w": "w",
        }

    # To Quaternion (Godot's native type) #
    func to_quaternion() -> Quaternion:
        return Quaternion(self.x, self.y, self.z, self.w)