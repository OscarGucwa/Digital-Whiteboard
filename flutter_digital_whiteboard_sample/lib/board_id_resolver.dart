class BoardIdResolver {
  //everyone is using board id "default" for now
  //we'll use it for collaborative drawing on a single board
  String resolveBoardId() {
    return "default";

    //later on we can have user specific boards or generated board ids
  }
}