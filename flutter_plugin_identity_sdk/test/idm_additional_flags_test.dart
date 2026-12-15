import 'package:flutter_plugin_identity_sdk/flutter_plugin_identity_sdk.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('flags survive a round trip through toMap', () {
    const flags = IdmAdditionalFlags(
      deDuplicationRequired: true,
      deduplicationSynchronous: false,
      manualReviewRequired: IdmManualReview.forced,
      clientTraceId: 'trace-1',
      customerDataMatchConfig: {'name': 'Y'},
      extra: {'someNewFlag': 'Y'},
    );
    final back = IdmAdditionalFlags.fromMap(flags.toMap());
    expect(back.toMap(), flags.toMap());
    expect(back.deDuplicationRequired, isTrue);
    expect(back.deduplicationSynchronous, isFalse);
    expect(back.manualReviewRequired, IdmManualReview.forced);
    expect(back.extra, {'someNewFlag': 'Y'});
  });

  test('every flag is described once', () {
    const all = IdmAdditionalFlags(
      manualReviewRequired: IdmManualReview.yes,
      customerDataMatchConfig: {'a': 'b'},
    );
    final keys = IdmAdditionalFlags.fields.map((f) => f.key).toList();
    expect(keys.toSet().length, keys.length);
    expect(keys.length, 47);
    for (final f in IdmAdditionalFlags.fields) {
      expect(f.android || f.iosServices.isNotEmpty, isTrue, reason: f.key);
    }
    expect(all.toMap().keys, everyElement(isIn(keys)));
    final dedup = IdmAdditionalFlags.fields.firstWhere(
      (f) => f.key == 'deDuplicationRequired',
    );
    expect(dedup.iosServices, [20, 10, 50, 175]);
    expect(dedup.label, 'De Duplication Required');
  });
}
