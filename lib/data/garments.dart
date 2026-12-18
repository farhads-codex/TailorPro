// Garment templates from the proposal (section 6.3).
// Urdu spellings are a first draft and must be reviewed by a native speaker / the tailor (Day 8).

class FieldDef {
  final String key;
  final String ru;
  final String ur;
  const FieldDef(this.key, this.ru, this.ur);
}

class Choice {
  final String key;
  final String ru;
  final String ur;
  const Choice(this.key, this.ru, this.ur);
}

class StyleGroup {
  final String key;
  final String ru;
  final String ur;
  final List<Choice> choices;
  const StyleGroup(this.key, this.ru, this.ur, this.choices);
}

class Garment {
  final String key;
  final String ru;
  final String ur;
  final List<FieldDef> fields;
  final List<StyleGroup> styles;
  const Garment(this.key, this.ru, this.ur, this.fields, this.styles);
}

const FieldDef _lambai = FieldDef('lambai', 'Lambai', 'لمبائی');
const FieldDef _teera = FieldDef('teera', 'Teera', 'تیرا');
const FieldDef _bazu = FieldDef('bazu', 'Bazu', 'بازو');
const FieldDef _chhati = FieldDef('chhati', 'Chhati', 'چھاتی');
const FieldDef _kamar = FieldDef('kamar', 'Kamar', 'کمر');
const FieldDef _gala = FieldDef('gala', 'Gala', 'گلا');
const FieldDef _kaff = FieldDef('kaff', 'Kaff', 'کف');
const FieldDef _kulha = FieldDef('kulha', 'Kulha', 'کولہا');
const FieldDef _ran = FieldDef('ran', 'Ran', 'ران');
const FieldDef _gher = FieldDef('gher', 'Gher', 'گھیر');

const Choice _no = Choice('none', 'No', 'نہیں');
const Choice _yes = Choice('yes', 'Yes', 'ہاں');
const Choice _plain = Choice('plain', 'Plain', 'سادہ');

const StyleGroup _jaib = StyleGroup('jaib', 'Jaib (pockets)', 'جیب', [
  Choice('side', 'Side', 'سائیڈ'),
  Choice('front', 'Front', 'فرنٹ'),
  Choice('both', 'Both', 'دونوں'),
]);

const StyleGroup _lining = StyleGroup('lining', 'Lining', 'استر', [_no, _yes]);

const List<Garment> kGarments = [
  Garment('kameez', 'Kameez', 'قمیض', [
    _lambai,
    _teera,
    _bazu,
    _chhati,
    _kamar,
    FieldDef('daman', 'Daman / Gher', 'دامن / گھیر'),
    _gala,
    _kaff,
    FieldDef('bazu_moti', 'Bazu Moti (upper arm)', 'بازو موٹائی'),
    _kulha,
  ], [
    StyleGroup('gala_style', 'Gala style', 'گلا اسٹائل', [
      Choice('band', 'Band', 'بینڈ'),
      Choice('collar', 'Collar', 'کالر'),
      Choice('round', 'Round', 'گول'),
    ]),
    StyleGroup('patti', 'Patti (front placket)', 'پٹی', [
      _plain,
      Choice('covered', 'Covered', 'کور'),
      Choice('design', 'Design', 'ڈیزائن'),
    ]),
    _jaib,
    StyleGroup('chaak', 'Chaak (side slit)', 'چاک', [
      Choice('normal', 'Normal', 'عام'),
      Choice('high', 'High', 'اونچا'),
      _no,
    ]),
    StyleGroup('daman_shape', 'Daman shape', 'دامن شکل', [
      Choice('round', 'Round', 'گول'),
      Choice('straight', 'Straight', 'سیدھا'),
    ]),
    StyleGroup('kaff_style', 'Kaff style', 'کف اسٹائل', [
      Choice('single', 'Single', 'سنگل'),
      Choice('double', 'Double', 'ڈبل'),
      _plain,
    ]),
  ]),
  Garment('shalwar', 'Shalwar / Pajama', 'شلوار / پاجامہ', [
    _lambai,
    FieldDef('pancha', 'Pancha (bottom width)', 'پانچہ'),
    _kamar,
    _gher,
    _ran,
    _kulha,
  ], [
    StyleGroup('type', 'Type', 'قسم', [
      Choice('shalwar', 'Shalwar', 'شلوار'),
      Choice('patiala', 'Patiala', 'پٹیالہ'),
      Choice('pajama', 'Pajama', 'پاجامہ'),
    ]),
    StyleGroup('waist', 'Waist', 'کمر کی قسم', [
      Choice('nala', 'Nala', 'ناڑا'),
      Choice('elastic', 'Elastic', 'ایلاسٹک'),
    ]),
    _jaib,
    StyleGroup('pancha_style', 'Pancha style', 'پانچہ اسٹائل', [
      _plain,
      Choice('cuff', 'Cuff', 'کف'),
    ]),
  ]),
  Garment('waskat', 'Waistcoat (Waskat)', 'واسکٹ', [
    _lambai,
    _teera,
    _chhati,
    _kamar,
    FieldDef('gala_depth', 'Gala (neck depth)', 'گلا گہرائی'),
    _kulha,
  ], [
    StyleGroup('collar', 'Collar', 'کالر', [
      Choice('v', 'V-neck', 'وی'),
      Choice('collar', 'Collar', 'کالر'),
      Choice('round', 'Round', 'گول'),
    ]),
    _jaib,
    StyleGroup('buttons', 'Buttons', 'بٹن', [
      Choice('5', '5', '۵'),
      Choice('6', '6', '۶'),
      Choice('7', '7', '۷'),
    ]),
    _lining,
  ]),
  Garment('pant', 'Pant / Trouser', 'پینٹ', [
    _lambai,
    _kamar,
    _kulha,
    _ran,
    FieldDef('gutna', 'Gutna (knee)', 'گھٹنا'),
    FieldDef('mori', 'Pancha / Mori', 'موری'),
    FieldDef('rise', 'Rise', 'رائز'),
  ], [
    StyleGroup('pleats', 'Pleats', 'پلیٹس', [
      _no,
      Choice('single', 'Single', 'سنگل'),
      Choice('double', 'Double', 'ڈبل'),
    ]),
    StyleGroup('pockets', 'Pockets', 'جیبیں', [
      Choice('slant', 'Slant', 'ترچھی'),
      Choice('straight', 'Straight', 'سیدھی'),
    ]),
    StyleGroup('belt_loops', 'Belt loops', 'بیلٹ لوپ', [_yes, _no]),
  ]),
  Garment('shirt', 'Shirt', 'شرٹ', [
    _lambai,
    _teera,
    _bazu,
    _chhati,
    _kamar,
    FieldDef('collar_size', 'Gala (collar)', 'کالر'),
    _kaff,
  ], [
    StyleGroup('collar_type', 'Collar type', 'کالر کی قسم', [
      Choice('regular', 'Regular', 'عام'),
      Choice('spread', 'Spread', 'چوڑا'),
      Choice('button_down', 'Button-down', 'بٹن ڈاؤن'),
    ]),
    StyleGroup('cuff', 'Cuff', 'کف', [
      Choice('single', 'Single', 'سنگل'),
      Choice('double', 'Double', 'ڈبل'),
    ]),
    StyleGroup('pocket', 'Pocket', 'جیب', [_yes, _no]),
  ]),
  Garment('coat', 'Coat / Pant-Coat', 'کوٹ / پینٹ کوٹ', [
    _lambai,
    _teera,
    _bazu,
    _chhati,
    _kamar,
    _kulha,
    FieldDef('pant_lambai', 'Pant Lambai', 'پینٹ لمبائی'),
    FieldDef('pant_kamar', 'Pant Kamar', 'پینٹ کمر'),
    FieldDef('pant_mori', 'Pant Mori', 'پینٹ موری'),
  ], [
    StyleGroup('buttons', 'Buttons', 'بٹن', [
      Choice('1', '1', '۱'),
      Choice('2', '2', '۲'),
      Choice('3', '3', '۳'),
    ]),
    StyleGroup('vents', 'Vents', 'چاک', [
      Choice('single', 'Single', 'سنگل'),
      Choice('double', 'Double', 'ڈبل'),
      _no,
    ]),
    _lining,
    StyleGroup('lapel', 'Lapel', 'لیپل', [
      Choice('notch', 'Notch', 'نوچ'),
      Choice('peak', 'Peak', 'پیک'),
    ]),
  ]),
  Garment('sherwani', 'Sherwani / Prince Coat', 'شیروانی / پرنس کوٹ', [
    _lambai,
    _teera,
    _bazu,
    _chhati,
    _kamar,
    _gala,
    _kulha,
  ], [
    StyleGroup('collar', 'Collar', 'کالر', [
      Choice('band', 'Band', 'بینڈ'),
      Choice('open', 'Open', 'کھلا'),
    ]),
    StyleGroup('buttons', 'Buttons', 'بٹن', [
      Choice('6', '6', '۶'),
      Choice('7', '7', '۷'),
      Choice('8', '8', '۸'),
    ]),
    _lining,
  ]),
];

Garment garmentByKey(String key) {
  for (final g in kGarments) {
    if (g.key == key) return g;
  }
  return kGarments.first;
}
