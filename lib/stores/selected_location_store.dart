import 'package:mobx/mobx.dart';
import 'package:mysterium_vpn/models/models.dart';

part 'selected_location_store.g.dart';

class SelectedLocationStore = _SelectedLocationStore with _$SelectedLocationStore;

abstract class _SelectedLocationStore with Store {
  @observable
  VPNLocation? value;
}
