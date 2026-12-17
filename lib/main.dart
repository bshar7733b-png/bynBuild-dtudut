import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const gold = Color(0xFFD6AD60);
const bg = Color(0xFF101114);
const panel = Color(0xFF1B1D22);
const whatsappNumber = '967773332124';
const instagramUrl = 'https://www.instagram.com/sjn5t?gwpx=OTA0N2N1c250dGU3';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TawseelApp());
}

class TawseelApp extends StatelessWidget {
  const TawseelApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'توصيل',
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(seedColor: gold, brightness: Brightness.dark),
      useMaterial3: true,
      fontFamily: 'Arial',
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: panel,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: gold)),
        labelStyle: const TextStyle(color: Colors.white70),
      ),
    ),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> meals = [];
  List<Map<String, dynamic>> couriers = [];
  List<Map<String, dynamic>> orders = [];
  final Map<int, int> cart = {};
  bool loading = true;
  String category = 'الكل';
  final categories = ['الكل', 'وجبات', 'بيتزا', 'برجر', 'مشروبات', 'حلويات'];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    meals = _decode(p.getString('meals')) ?? [
      {'name':'وجبة دجاج','category':'وجبات','price':1800,'description':'وجبة دجاج لذيذة'},
      {'name':'بيتزا مشكلة','category':'بيتزا','price':2500,'description':'بيتزا بالجبن والخضار'},
      {'name':'برجر لحم','category':'برجر','price':2000,'description':'برجر طازج'},
      {'name':'عصير طبيعي','category':'مشروبات','price':700,'description':'عصير منعش'},
      {'name':'كيكة شوكولاتة','category':'حلويات','price':1200,'description':'قطعة كيك بالشوكولاتة'},
    ];
    couriers = _decode(p.getString('couriers')) ?? [];
    orders = _decode(p.getString('orders')) ?? [];
    await _save();
    if (mounted) setState(() => loading = false);
  }

  List<Map<String, dynamic>>? _decode(String? s) {
    if (s == null) return null;
    try { return (jsonDecode(s) as List).map((e) => Map<String, dynamic>.from(e)).toList(); } catch (_) { return null; }
  }
  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('meals', jsonEncode(meals));
    await p.setString('couriers', jsonEncode(couriers));
    await p.setString('orders', jsonEncode(orders));
  }

  int get total => cart.entries.fold(0, (s, e) => s + (meals[e.key]['price'] as num).toInt() * e.value);
  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر فتح الرابط. تأكد من اتصال الإنترنت.')));
    }
  }
  Future<void> _contactWhatsApp([String message = 'مرحباً، أريد الاستفسار عن تطبيق توصيل']) =>
      _openUrl('https://wa.me/$whatsappNumber?text=${Uri.encodeComponent(message)}');

  Future<void> _checkout() async {
    if (cart.isEmpty) return;
    final name = TextEditingController(), phone = TextEditingController(), address = TextEditingController(), notes = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: panel, title: const Text('بيانات التوصيل'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم العميل')),
        const SizedBox(height: 10), TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم الهاتف')),
        const SizedBox(height: 10), TextField(controller: address, decoration: const InputDecoration(labelText: 'العنوان بالتفصيل')),
        const SizedBox(height: 10), TextField(controller: notes, decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تأكيد الطلب'))],
    ));
    if (ok != true) return;
    if (name.text.trim().isEmpty || phone.text.trim().isEmpty || address.text.trim().isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أكمل الاسم ورقم الهاتف والعنوان')));
      return;
    }
    final lines = cart.entries.map((e) => '${meals[e.key]['name']} × ${e.value}').join('\n');
    final order = {'id': DateTime.now().millisecondsSinceEpoch.toString(), 'name':name.text.trim(),
      'phone':phone.text.trim(),'address':address.text.trim(),'notes':notes.text.trim(),
      'items':lines,'total':total,'status':'جديد','date':DateTime.now().toString().substring(0,16)};
    orders.insert(0, order);
    await _save();
    final message = 'طلب جديد من تطبيق توصيل\nالاسم: ${order['name']}\nالهاتف: ${order['phone']}\nالعنوان: ${order['address']}\nالطلبات:\n$lines\nالإجمالي: $total\nملاحظات: ${order['notes']}';
    cart.clear();
    if (mounted) { setState(() {}); Navigator.pop(context); }
    await _contactWhatsApp(message);
  }

  Future<void> _adminLogin() async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: panel, title: const Text('دخول الإدارة'),
      content: TextField(controller: c, obscureText: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'رمز التحكم')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text == '773331'), child: const Text('دخول'))],
    ));
    if (ok == true && mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => AdminPage(
      meals: meals, couriers: couriers, orders: orders, save: _save, changed: () => setState(() {}),
    )));
    else if (ok == false && c.text.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('رمز التحكم غير صحيح')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = meals.asMap().entries.where((e) => category == 'الكل' || e.value['category'] == category).toList();
    return Directionality(textDirection: TextDirection.rtl, child: Scaffold(
      appBar: AppBar(backgroundColor: bg, title: const Row(children: [
        Icon(Icons.delivery_dining, color: gold, size: 30), SizedBox(width: 8),
        Text('توصيل', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
      ]), actions: [
        IconButton(onPressed: _adminLogin, icon: const Icon(Icons.admin_panel_settings_outlined, color: gold), tooltip: 'لوحة الإدارة'),
        IconButton(onPressed: () => showModalBottomSheet(context: context, backgroundColor: panel, builder: (_) => _cartSheet()), icon: Badge(label: Text('${cart.values.fold(0,(a,b)=>a+b)}'), child: const Icon(Icons.shopping_bag_outlined))),
      ]),
      body: loading ? const Center(child: CircularProgressIndicator(color: gold)) : RefreshIndicator(
        onRefresh: _load, child: ListView(padding: const EdgeInsets.all(16), children: [
          Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(colors: [Color(0xFF34302A), Color(0xFF17181B)])),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('طعامك المفضل.. إلى بابك', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: gold)),
              SizedBox(height: 8), Text('اطلب بسهولة وتابع طلبك مع فريق التوصيل.', style: TextStyle(color: Colors.white70)),
            ]),
          ),
          const SizedBox(height: 22), const Text('الأقسام', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12), SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, children: categories.map((v) =>
            Padding(padding: const EdgeInsets.only(left: 8), child: ChoiceChip(label: Text(v), selected: category == v,
              selectedColor: gold, labelStyle: TextStyle(color: category == v ? Colors.black : Colors.white),
              onSelected: (_) => setState(() => category = v))).toList())),
          const SizedBox(height: 18), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('قائمة الطعام', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('${visible.length} أصناف', style: const TextStyle(color: Colors.white54)),
          ]),
          const SizedBox(height: 10),
          if (visible.isEmpty) const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('لا توجد أصناف في هذا القسم حالياً'))),
          ...visible.map((e) => _mealCard(e.key, e.value)),
          const SizedBox(height: 20), const Divider(color: Colors.white12),
          const Text('تواصل معنا', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 10),
          OutlinedButton.icon(onPressed: _contactWhatsApp, icon: const Icon(Icons.chat, color: Color(0xFF25D366)), label: const Text('عبر واتساب')),
          OutlinedButton.icon(onPressed: () => _openUrl(instagramUrl), icon: const Icon(Icons.camera_alt_outlined, color: gold), label: const Text('إنستغرام')),
          const SizedBox(height: 12), const Center(child: Text('تطبيق توصيل', style: TextStyle(color: Colors.white38))),
        ]),
      ),
      floatingActionButton: cart.isEmpty ? null : FloatingActionButton.extended(
        backgroundColor: gold, foregroundColor: Colors.black,
        onPressed: () => showModalBottomSheet(context: context, backgroundColor: panel, builder: (_) => _cartSheet()),
        icon: const Icon(Icons.shopping_cart), label: Text('السلة • $total'),
      ),
    ));
  }

  Widget _mealCard(int i, Map<String, dynamic> m) => Card(color: panel, margin: const EdgeInsets.only(bottom: 10), child: ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
    leading: Container(width: 48, height: 48, decoration: BoxDecoration(color: gold.withValues(alpha: .13), borderRadius: BorderRadius.circular(14)),
      child: const Icon(Icons.restaurant, color: gold, size: 28)),
    title: Text('${m['name']}', style: const TextStyle(fontWeight: FontWeight.bold)),
    subtitle: Text('${m['description'] ?? ''}\n${m['price']} ريال', style: const TextStyle(color: Colors.white60)),
    isThreeLine: true,
    trailing: IconButton(onPressed: () => setState(() => cart[i] = (cart[i] ?? 0) + 1),
      icon: const Icon(Icons.add_circle, color: gold, size: 30)),
  ));

  Widget _cartSheet() => Directionality(textDirection: TextDirection.rtl, child: SafeArea(child: Padding(
    padding: const EdgeInsets.all(18), child: StatefulBuilder(builder: (ctx, setSheet) => Column(mainAxisSize: MainAxisSize.min, children: [
      const Text('سلة الطلبات', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      if (cart.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('السلة فارغة')),
      ...cart.entries.toList().map((e) => ListTile(title: Text('${meals[e.key]['name']}'),
        subtitle: Text('${meals[e.key]['price']} ريال'),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(onPressed: () { setState(() { if (e.value <= 1) cart.remove(e.key); else cart[e.key] = e.value - 1; }); setSheet(() {}); }, icon: const Icon(Icons.remove_circle_outline)),
          Text('${cart[e.key] ?? 0}'),
          IconButton(onPressed: () { setState(() => cart[e.key] = (cart[e.key] ?? 0) + 1); setSheet(() {}); }, icon: const Icon(Icons.add_circle_outline)),
        ]))),
      const Divider(), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('الإجمالي'), Text('$total ريال', style: const TextStyle(color: gold, fontWeight: FontWeight.bold))]),
      const SizedBox(height: 12), SizedBox(width: double.infinity, child: FilledButton(
        style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
        onPressed: cart.isEmpty ? null : _checkout, child: const Text('إتمام الطلب'))),
    ])),
  )));

}

class AdminPage extends StatefulWidget {
  final List<Map<String,dynamic>> meals, couriers, orders;
  final Future<void> Function() save;
  final VoidCallback changed;
  const AdminPage({super.key, required this.meals, required this.couriers, required this.orders, required this.save, required this.changed});
  @override
  State<AdminPage> createState() => _AdminPageState();
}
class _AdminPageState extends State<AdminPage> with SingleTickerProviderStateMixin {
  late final TabController tabs = TabController(length: 3, vsync: this);
  @override
  void dispose() { tabs.dispose(); super.dispose(); }
  Future<void> _addMeal() async {
    final n = TextEditingController(), d = TextEditingController(), p = TextEditingController();
    String cat = 'وجبات';
    final ok = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
      backgroundColor: panel, title: const Text('إضافة صنف'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: n, decoration: const InputDecoration(labelText: 'اسم الصنف')),
        const SizedBox(height: 8), TextField(controller: d, decoration: const InputDecoration(labelText: 'الوصف')),
        const SizedBox(height: 8), TextField(controller: p, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر بالريال')),
        const SizedBox(height: 8), DropdownButtonFormField<String>(value: cat, items: ['وجبات','بيتزا','برجر','مشروبات','حلويات'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(), onChanged:(v)=>setD(()=>cat=v??cat), decoration: const InputDecoration(labelText:'القسم')),
      ])),
      actions: [TextButton(onPressed:()=>Navigator.pop(ctx,false), child:const Text('إلغاء')), FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('حفظ'))],
    )));
    final price = int.tryParse(p.text);
    if (ok == true && n.text.trim().isNotEmpty && price != null && price > 0) {
      setState(() => widget.meals.add({'name':n.text.trim(),'description':d.text.trim(),'price':price,'category':cat}));
      await widget.save(); widget.changed();
    }
  }
  Future<void> _addCourier() async {
    final n=TextEditingController(), p=TextEditingController();
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(backgroundColor:panel,title:const Text('إضافة موصل'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:n,decoration:const InputDecoration(labelText:'اسم الموصل')),const SizedBox(height:8),TextField(controller:p,keyboardType:TextInputType.phone,decoration:const InputDecoration(labelText:'رقم الهاتف'))]),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('حفظ'))]));
    if(ok==true && n.text.trim().isNotEmpty && p.text.trim().isNotEmpty){
      setState(()=>widget.couriers.add({'name':n.text.trim(),'phone':p.text.trim()})); await widget.save(); widget.changed();
    }
  }
  @override
  Widget build(BuildContext context)=>Directionality(textDirection:TextDirection.rtl,child:Scaffold(
    appBar:AppBar(title:const Text('لوحة تحكم صاحب التطبيق'),bottom:TabBar(controller:tabs,tabs:const [Tab(text:'الطلبات'),Tab(text:'الأصناف'),Tab(text:'الموصلون')])),
    body:TabBarView(controller:tabs,children:[
      ListView(padding:const EdgeInsets.all(12),children:[
        if(widget.orders.isEmpty) const Center(child:Padding(padding:EdgeInsets.all(30),child:Text('لا توجد طلبات حتى الآن'))),
        ...widget.orders.map((o)=>Card(color:panel,child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('طلب رقم ${o['id']}',style:const TextStyle(color:gold,fontWeight:FontWeight.bold)),
          const SizedBox(height:6),Text('العميل: ${o['name']} • ${o['phone']}'),
          Text('العنوان: ${o['address']}'),Text('الأصناف: ${o['items']}'),
          Text('الإجمالي: ${o['total']} ريال'),Text('التاريخ: ${o['date']}'),
          DropdownButton<String>(value:['جديد','قيد التجهيز','خرج للتوصيل','تم التسليم','ملغي'].contains(o['status'])?o['status']:'جديد',
            items:['جديد','قيد التجهيز','خرج للتوصيل','تم التسليم','ملغي'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),
            onChanged:(v)async{if(v!=null){setState(()=>o['status']=v);await widget.save();}}),
          if(widget.couriers.isNotEmpty) DropdownButton<String>(hint:const Text('تعيين موصل'),items:widget.couriers.map((c)=>DropdownMenuItem<String>(value:'${c['name']}|${c['phone']}',child:Text('${c['name']} - ${c['phone']}'))).toList(),
            onChanged:(v)async{if(v!=null){o['courier']=v;await widget.save();setState((){});}}),
          if(o['courier']!=null) Text('الموصل: ${o['courier']}'),
        ])))),
      ]),
      ListView(padding:const EdgeInsets.all(12),children:[
        Align(alignment:Alignment.centerLeft,child:FilledButton.icon(onPressed:_addMeal,icon:const Icon(Icons.add),label:const Text('إضافة صنف'))),
        ...widget.meals.asMap().entries.map((e)=>Card(color:panel,child:ListTile(title:Text('${e.value['name']}'),subtitle:Text('${e.value['category']} • ${e.value['price']} ريال'),
          trailing:IconButton(icon:const Icon(Icons.delete_outline,color:Colors.redAccent),onPressed:()async{setState(()=>widget.meals.removeAt(e.key));await widget.save();}))),
      ]),
      ListView(padding:const EdgeInsets.all(12),children:[
        Align(alignment:Alignment.centerLeft,child:FilledButton.icon(onPressed:_addCourier,icon:const Icon(Icons.person_add_alt_1),label:const Text('إضافة موصل'))),
        if(widget.couriers.isEmpty) const Padding(padding:EdgeInsets.all(20),child:Text('لم تتم إضافة موصلين بعد')),
        ...widget.couriers.asMap().entries.map((e)=>Card(color:panel,child:ListTile(title:Text('${e.value['name']}'),subtitle:Text('${e.value['phone']}'),
          trailing:IconButton(icon:const Icon(Icons.delete_outline,color:Colors.redAccent),onPressed:()async{setState(()=>widget.couriers.removeAt(e.key));await widget.save();}))),
      ]),
    ]),
  ));
}
