(*
  Tank dolum süreci - OpenPLC (IEC 61131-3 Structured Text)

  Modbus haritası (OpenPLC varsayılanı):
    Coil 0  (%QX0.0) pompa         : HMI çalıştırır / durdurur
    Coil 1  (%QX0.1) vana          : boşaltma vanası
    Coil 2  (%QX0.2) alarm_yuksek  : seviye üst sınıra 50 birimden yakın
    Coil 3  (%QX0.3) tasma         : tank taştı (seviye 1000)
    HR 0    (%QW0)   seviye        : 0..1000
    HR 1    (%QW1)   ust_sinir     : güvenlik kilidi eşiği (varsayılan 850)

  Güvenlik kilidi: seviye ust_sinir'e ulaşınca pompa PLC tarafından durdurulur.
  Saldırı senaryosu: yetkisiz biri Modbus ile ust_sinir'i 1000 yapıp pompayı çalıştırırsa tank taşar.
*)
PROGRAM tank
  VAR
    pompa AT %QX0.0 : BOOL;
    vana AT %QX0.1 : BOOL;
    alarm_yuksek AT %QX0.2 : BOOL;
    tasma AT %QX0.3 : BOOL;
    seviye AT %QW0 : INT;
    ust_sinir AT %QW1 : INT;
  END_VAR
  VAR
    sayac : INT := 0;
    ilk : BOOL := TRUE;
  END_VAR

  IF ilk THEN
    seviye := 300;
    ust_sinir := 850;
    ilk := FALSE;
  END_IF;

  sayac := sayac + 1;
  IF sayac >= 5 THEN
    sayac := 0;
    IF pompa THEN seviye := seviye + 10; END_IF;
    IF vana AND seviye > 8 THEN seviye := seviye - 8; END_IF;
    IF seviye > 0 THEN seviye := seviye - 1; END_IF;
    IF seviye > 1000 THEN seviye := 1000; END_IF;
  END_IF;

  IF seviye >= ust_sinir THEN
    pompa := FALSE;
  END_IF;

  alarm_yuksek := seviye >= (ust_sinir - 50);
  tasma := seviye >= 1000;
END_PROGRAM


CONFIGURATION Config0
  RESOURCE Res0 ON PLC
    TASK task0(INTERVAL := T#100ms, PRIORITY := 0);
    PROGRAM instance0 WITH task0 : tank;
  END_RESOURCE
END_CONFIGURATION
