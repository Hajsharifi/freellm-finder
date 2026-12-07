import 'package:flutter_test/flutter_test.dart';

import 'package:freellm_finder/probe/probe_redaction.dart';

void main() {
  test('a plain key is replaced', () {
    expect(redactSecret('invalid key sk-test', 'sk-test'), 'invalid key ***');
  });

  test('a null or empty key leaves the value alone', () {
    expect(redactSecret('nothing to hide', null), 'nothing to hide');
    expect(redactSecret('nothing to hide', ''), 'nothing to hide');
  });

  test('a key with a quote is replaced in its JSON-escaped form', () {
    const key = r'pa$$"word';

    final redacted = redactSecret(r'invalid key pa$$\"word', key);

    expect(redacted, 'invalid key ***');
    expect(redacted, isNot(contains(r'pa$$')));
  });

  test('a key with a backslash is replaced in its JSON-escaped form', () {
    const key = r'back\slash';

    final redacted = redactSecret(r'invalid key back\\slash', key);

    expect(redacted, 'invalid key ***');
  });

  test('a key with a space is replaced in its query-encoded form', () {
    const key = 'has space';

    expect(redactSecret('url?key=has+space', key), 'url?key=***');
    expect(redactSecret('url?key=has%20space', key), 'url?key=***');
  });

  test('a key with a slash is replaced in its percent-encoded form', () {
    const key = 'a/b+c';

    expect(redactSecret('url?key=a%2Fb%2Bc', key), 'url?key=***');
  });

  test('a key with a slash is replaced in a lower-case percent-encoded form',
      () {
    // Percent-encoding is case-insensitive for its hex digits, so a provider
    // that echoes `a%2fb` hides the key just as well as `a%2Fb`.
    const key = 'a/b+c';

    expect(redactSecret('url?key=a%2fb%2bc', key), 'url?key=***');
  });

  test('a key with a slash is replaced in a mixed-case percent-encoded form',
      () {
    const key = 'a/b+c';

    expect(redactSecret('url?key=a%2Fb%2bc', key), 'url?key=***');
  });

  test('the longest variant is replaced first', () {
    const key = r'\';

    // The JSON-escaped form of a single backslash is two backslashes.
    final redacted = redactSecret(r'value \\ here', key);

    expect(redacted, 'value *** here');
  });

  test('a nullable value stays null', () {
    expect(redactSecretNullable(null, 'sk-test'), isNull);
  });

  test('keeps a 30-character model id at the default threshold', () {
    // A model id is not a credential, so it must survive the masking.
    const modelId = 'claude-3-7-sonnet-20250219';

    expect(
      redactOpaqueCredentials('model $modelId failed'),
      'model $modelId failed',
    );
  });

  test('masks a 30-character credential when the threshold is lowered to 24',
      () {
    const credential = 'aB3dE5fG7hI9jK1lM3nO5pQ7rS9';

    final redacted =
        redactOpaqueCredentials('token $credential rejected', minLength: 24);

    expect(redacted, 'token *** rejected');
  });

  test('keeps a 30-character credential at the default threshold', () {
    const credential = 'aB3dE5fG7hI9jK1lM3nO5pQ7rS9';

    expect(
      redactOpaqueCredentials('token $credential rejected'),
      'token $credential rejected',
    );
  });

  test('a token without a digit is not masked', () {
    const word = 'abcdefghijklmnopqrstuvwxyzabcdefgh';

    expect(
      redactOpaqueCredentials('value $word here'),
      'value $word here',
    );
  });
}
