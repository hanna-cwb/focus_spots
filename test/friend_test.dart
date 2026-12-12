import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_spots/models.dart';

Friend studyingSince(Duration duration) => Friend.fromMap('1', {
      'name': 'Mia',
      'studyingSince': Timestamp.fromDate(DateTime.now().subtract(duration)),
    });

void main() {
  test('friend is offline when no session is running', () {
    final friend = Friend.fromMap('1', {});
    expect(friend.isStudying, false);
    expect(friend.name, 'No name');
  });

  test('friend counts as offline after 4 hours', () {
    expect(studyingSince(const Duration(minutes: 40)).isStudying, true);
    expect(studyingSince(const Duration(hours: 5)).isStudying, false);
  });
}
