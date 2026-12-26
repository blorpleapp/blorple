import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/models_provider.dart';

class _Dependency extends Notifier<int> {
  @override
  int build() => 0;
  void change() => state++;
}

void main() {
  test('the model list arrives when it reloads with no page open', () async {
    final dependency = NotifierProvider<_Dependency, int>(_Dependency.new);
    final container = ProviderContainer(
      overrides: [
        unifiedModelsProvider.overrideWith((ref) async {
          final version = ref.watch(dependency);
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return [
            UnifiedModel(
              id: 'v$version',
              name: 'Model',
              isLocal: true,
              size: 0,
              backend: 'local',
            ),
          ];
        }),
      ],
    );
    addTearDown(container.dispose);
    final reader = Provider((ref) => () => readModelsAfresh(ref));

    final models = container.read(reader)();
    container.read(dependency.notifier).change();
    expect((await models.timeout(const Duration(seconds: 2))).single.id, 'v1');
  });
}
