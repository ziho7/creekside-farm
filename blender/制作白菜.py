"""Give the new cabbage seed the art used in the existing vegetable beds."""
import bpy


def build_napa(library):
    for stage in range(3):
        original = library.children[f"cabbage_{stage}"]
        collection = bpy.data.collections.new(f"napa_{stage}")
        library.children.link(collection)
        for plant in original.objects:
            collection.objects.link(plant)
        yield collection
