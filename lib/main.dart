import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'core/database/app_database.dart';
import 'core/services/report_export.dart';

Future<void> main() async { WidgetsFlutterBinding.ensureInitialized(); runApp(const ShopApp()); }

class ShopApp extends StatefulWidget { const ShopApp({super.key}); @override State<ShopApp> createState()=>_ShopAppState(); }
class _ShopAppState extends State<ShopApp> {
  StoreRecord? store; bool loading=true; bool bn=true; bool dark=true;
  @override void initState(){super.initState();_load();}
  Future<void> _load() async {store=await AppDatabase.instance.getStore(); if(store!=null){bn=(await AppDatabase.instance.setting(store!.id,'language')??'bn')=='bn';dark=(await AppDatabase.instance.setting(store!.id,'theme')??'dark')=='dark';} if(mounted)setState(()=>loading=false);}
  @override
  Widget build(BuildContext context) {
    final seed = const Color(0xFF00C6D4);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Shop Management',
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        scaffoldBackgroundColor: const Color(0xFFF3F6FA),
        cardTheme: CardThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark, surface: const Color(0xFF151A20)),
        scaffoldBackgroundColor: const Color(0xFF0B0F14),
        cardTheme: CardThemeData(color: const Color(0xFF151A20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
      ),
      home: loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : store == null
              ? SetupScreen(onDone: (s) { setState(() => store = s); })
              : HomeShell(
                  store: store!, bn: bn, dark: dark,
                  onLanguage: (v) async {
                    bn = v;
                    await AppDatabase.instance.setSetting(store!.id, 'language', v ? 'bn' : 'en');
                    setState(() {});
                  },
                  onTheme: (v) async {
                    dark = v;
                    await AppDatabase.instance.setSetting(store!.id, 'theme', v ? 'dark' : 'light');
                    setState(() {});
                  },
                ),
    );
  }
}

class SetupScreen extends StatefulWidget {const SetupScreen({super.key,required this.onDone});final ValueChanged<StoreRecord> onDone;@override State<SetupScreen> createState()=>_SetupScreenState();}
class _SetupScreenState extends State<SetupScreen> {
  final name = TextEditingController();
  final owner = TextEditingController();
  bool saving = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.storefront_rounded, size: 54, color: Color(0xFF00C6D4)),
                    const SizedBox(height: 16),
                    Text('Set up your store', style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    const Text('Your store name and unique ID are permanent.', textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    TextField(controller: name, decoration: const InputDecoration(labelText: 'Store name *', border: OutlineInputBorder())),
                    const SizedBox(height: 14),
                    TextField(controller: owner, decoration: const InputDecoration(labelText: 'Owner / Proprietor name (optional)', border: OutlineInputBorder())),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: saving ? null : () async {
                        if (name.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Store name is required')));
                          return;
                        }
                        setState(() => saving = true);
                        final s = await AppDatabase.instance.createStore(name.text, owner.text);
                        if (mounted) widget.onDone(s);
                      },
                      child: Text(saving ? 'Please wait…' : 'Create store'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
}

class HomeShell extends StatefulWidget {const HomeShell({super.key,required this.store,required this.bn,required this.dark,required this.onLanguage,required this.onTheme});final StoreRecord store;final bool bn,dark;final ValueChanged<bool> onLanguage,onTheme;@override State<HomeShell> createState()=>_HomeShellState();}
class _HomeShellState extends State<HomeShell>{int index=0;String get t=>widget.bn?'':' ';String label(String en,String bn)=>widget.bn?bn:en;@override Widget build(BuildContext context){final titles=[label('Dashboard','ড্যাশবোর্ড'),label('New Deposit','নতুন জমা'),label('Customers','গ্রাহক'),label('Areas','এলাকা'),label('Reports','রিপোর্ট'),label('Settings','সেটিংস')];final pages=[DashboardPage(store:widget.store,bn:widget.bn),DepositPage(store:widget.store,bn:widget.bn),CustomersPage(store:widget.store,bn:widget.bn),AreasPage(store:widget.store,bn:widget.bn),ReportsPage(store:widget.store,bn:widget.bn),SettingsPage(store:widget.store,bn:widget.bn,dark:widget.dark,onLanguage:widget.onLanguage,onTheme:widget.onTheme)];return Scaffold(appBar:AppBar(title:Text(titles[index]),),drawer:NavigationDrawer(selectedIndex:index,onDestinationSelected:(i){Navigator.pop(context);setState(()=>index=i);},children:[Padding(padding:const EdgeInsets.fromLTRB(24,24,24,18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const CircleAvatar(radius:25,child:Icon(Icons.store)),const SizedBox(height:12),Text(widget.store.name,style:Theme.of(context).textTheme.titleLarge),Text('Shop Management',style:Theme.of(context).textTheme.bodySmall)])),const Divider(),NavigationDrawerDestination(icon:const Icon(Icons.dashboard_outlined),label:Text(label('Dashboard','ড্যাশবোর্ড'))),NavigationDrawerDestination(icon:const Icon(Icons.add_card),label:Text(label('Joma / Deposit','জমা'))),NavigationDrawerDestination(icon:const Icon(Icons.people_outline),label:Text(label('Customers','গ্রাহক'))),NavigationDrawerDestination(icon:const Icon(Icons.location_on_outlined),label:Text(label('Areas','এলাকা'))),NavigationDrawerDestination(icon:const Icon(Icons.assessment_outlined),label:Text(label('Reports','রিপোর্ট'))),NavigationDrawerDestination(icon:const Icon(Icons.settings_outlined),label:Text(label('Settings','সেটিংস')))]),body:IndexedStack(index:index,children:pages));}}

class DashboardPage extends StatefulWidget{const DashboardPage({super.key,required this.store,required this.bn});final StoreRecord store;final bool bn;@override State<DashboardPage> createState()=>_DashboardPageState();}
class _DashboardPageState extends State<DashboardPage>{late Future<Map<String,Object?>> f;@override void initState(){super.initState();f=AppDatabase.instance.stats(widget.store.id);}@override Widget build(BuildContext context)=>RefreshIndicator(onRefresh:()async{setState(()=>f=AppDatabase.instance.stats(widget.store.id));await f;},child:ListView(padding:const EdgeInsets.all(16),children:[Text(widget.store.name,style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.bold)),const SizedBox(height:4),Text(DateFormat('EEEE, d MMMM yyyy').format(DateTime.now())),const SizedBox(height:18),FutureBuilder<Map<String,Object?>>(future:f,builder:(c,s){if(!s.hasData)return const Center(child:CircularProgressIndicator());final d=s.data!;return GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:2,childAspectRatio:1.25,crossAxisSpacing:12,mainAxisSpacing:12,children:[StatCard(title:widget.bn?'মোট গ্রাহক':'Total customers',value:'${d['customers']}',icon:Icons.people),StatCard(title:widget.bn?'আজকের জমা':'Today deposits',value:money(d['today']),icon:Icons.today),StatCard(title:widget.bn?'মোট জমা':'Total deposits',value:money(d['total']),icon:Icons.account_balance_wallet),StatCard(title:widget.bn?'মোট লেনদেন':'Transactions',value:'${d['deposit_count']}',icon:Icons.receipt_long)]);}),const SizedBox(height:18),Card(child:ListTile(leading:const Icon(Icons.verified_user_outlined),title:Text(widget.bn?'স্টোর পরিচিতি':'Store identity'),subtitle:SelectableText(widget.store.id),trailing:const Icon(Icons.lock_outline))) ]));}
String money(Object? paisa)=>'৳${((paisa as num? ?? 0)/100).toStringAsFixed(2)}';
class StatCard extends StatelessWidget{const StatCard({super.key,required this.title,required this.value,required this.icon});final String title,value;final IconData icon;@override Widget build(BuildContext context)=>Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Icon(icon,color:Theme.of(context).colorScheme.primary,size:26),Text(title,style:Theme.of(context).textTheme.bodyMedium),FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,child:Text(value,style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.bold))) ])));}

class DepositPage extends StatefulWidget{const DepositPage({super.key,required this.store,required this.bn});final StoreRecord store;final bool bn;@override State<DepositPage> createState()=>_DepositPageState();}
class _DepositPageState extends State<DepositPage>{List<Map<String,Object?>> customers=[];List<Map<String,Object?>> deposits=[];String? selected;final amount=TextEditingController(),remarks=TextEditingController();bool busy=false;@override void initState(){super.initState();load();}Future<void> load()async{customers=await AppDatabase.instance.customers(widget.store.id);deposits=await AppDatabase.instance.deposits(widget.store.id);if(mounted)setState((){});}String l(String e,String b)=>widget.bn?b:e;@override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(16),children:[Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Text(l('Record a deposit','জমা এন্ট্রি করুন'),style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:14),DropdownButtonFormField<String>(value:selected,decoration:InputDecoration(labelText:l('Select customer','গ্রাহক নির্বাচন করুন'),border:const OutlineInputBorder()),items:customers.map((c)=>DropdownMenuItem(value:c['id'] as String,child:Text(c['name'] as String))).toList(),onChanged:(v)=>setState(()=>selected=v)),Align(alignment:Alignment.centerRight,child:TextButton.icon(onPressed:()=>showCustomerDialog(context,widget.store.id,widget.bn).then((_){load();}),icon:const Icon(Icons.person_add_alt),label:Text(l('Add customer','নতুন গ্রাহক')))),TextField(controller:amount,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:l('Amount (৳)','টাকার পরিমাণ (৳)'),border:const OutlineInputBorder())),const SizedBox(height:12),TextField(controller:remarks,decoration:InputDecoration(labelText:l('Remarks (optional)','মন্তব্য (ঐচ্ছিক)'),border:const OutlineInputBorder())),const SizedBox(height:16),FilledButton.icon(onPressed:busy?null:()async{final a=double.tryParse(amount.text.trim());if(selected==null||a==null||a<=0){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(l('Choose a customer and enter a valid amount.','গ্রাহক নির্বাচন করে সঠিক পরিমাণ লিখুন।'))));return;}setState(()=>busy=true);try{await AppDatabase.instance.addDeposit(widget.store.id,selected!,a,remarks.text);amount.clear();remarks.clear();await load();if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(l('Deposit saved','জমা সংরক্ষিত হয়েছে'))));}finally{if(mounted)setState(()=>busy=false);}},icon:const Icon(Icons.save),label:Text(l('Save deposit','জমা সংরক্ষণ করুন')))]))),const SizedBox(height:18),Text(l('Recent deposits','সাম্প্রতিক জমা'),style:Theme.of(context).textTheme.titleLarge),...deposits.map((d)=>Card(child:ListTile(title:Text('${d['customer_name']}  •  ${money(d['amount_paisa'])}'),subtitle:Text('${DateFormat('d MMM yyyy, hh:mm a').format(DateTime.parse(d['deposited_at'] as String))}${(d['remarks'] as String).isEmpty?'':'\n${d['remarks']}'}'),isThreeLine:(d['remarks'] as String).isNotEmpty,leading:const CircleAvatar(child:Icon(Icons.south_west)),trailing:IconButton(tooltip:l('Void entry','বাতিল'),icon:const Icon(Icons.delete_outline),onPressed:()async{final ok=await confirm(context,l('Void this deposit? It will remain in the audit trail.','এই জমা বাতিল করবেন? ইতিহাসে থাকবে।'));if(ok){await AppDatabase.instance.voidDeposit(d['id'] as String);load();}}))))]);}

Future<bool> confirm(BuildContext c,String message)async=>(await showDialog<bool>(context:c,builder:(x)=>AlertDialog(content:Text(message),actions:[TextButton(onPressed:()=>Navigator.pop(x,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(x,true),child:const Text('Confirm'))])))??false;
Future<void> showCustomerDialog(BuildContext context,String sid,bool bn,{Map<String,Object?>? existing})async{final n=TextEditingController(text:existing?['name'] as String? ?? ''),f=TextEditingController(text:existing?['father_name'] as String? ?? ''),v=TextEditingController(text:existing?['village'] as String? ?? ''),p=TextEditingController(text:existing?['phone'] as String? ?? ''),note=TextEditingController(text:existing?['notes'] as String? ?? '');await showDialog(context:context,builder:(c)=>AlertDialog(title:Text(bn?'গ্রাহক তথ্য':'Customer details'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[for(final pair in <(String,TextEditingController)>[(bn?'নাম *':'Name *',n),(bn?'পিতার নাম':'Father name',f),(bn?'গ্রাম':'Village',v),(bn?'মোবাইল':'Phone',p),(bn?'মন্তব্য':'Notes',note)])Padding(padding:const EdgeInsets.only(bottom:10),child:TextField(controller:pair.$2,decoration:InputDecoration(labelText:pair.$1,border:const OutlineInputBorder())))])),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),FilledButton(onPressed:()async{if(n.text.trim().isEmpty)return;await AppDatabase.instance.saveCustomer(sid,id:existing?['id'] as String?,name:n.text,father:f.text,village:v.text,phone:p.text,notes:note.text);if(c.mounted)Navigator.pop(c);},child:const Text('Save'))]));}

class CustomersPage extends StatefulWidget{const CustomersPage({super.key,required this.store,required this.bn});final StoreRecord store;final bool bn;@override State<CustomersPage> createState()=>_CustomersPageState();}
class _CustomersPageState extends State<CustomersPage>{final search=TextEditingController();List<Map<String,Object?>> rows=[];@override void initState(){super.initState();load();search.addListener(load);}Future<void> load()async{rows=await AppDatabase.instance.customers(widget.store.id,search:search.text);if(mounted)setState((){});}@override Widget build(BuildContext context)=>Column(children:[Padding(padding:const EdgeInsets.all(16),child:Row(children:[Expanded(child:TextField(controller:search,decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:widget.bn?'গ্রাহক খুঁজুন':'Search customers',border:const OutlineInputBorder()))),const SizedBox(width:8),IconButton.filled(onPressed:()=>showCustomerDialog(context,widget.store.id,widget.bn).then((_){load();}),icon:const Icon(Icons.add))])),Expanded(child:rows.isEmpty?Center(child:Text(widget.bn?'কোনো গ্রাহক নেই':'No customers yet')):ListView.builder(padding:const EdgeInsets.symmetric(horizontal:12),itemCount:rows.length,itemBuilder:(c,i){final r=rows[i];return Card(child:ListTile(title:Text(r['name'] as String,style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text([r['father_name'],r['village'],r['phone']].where((x)=>x!=null&&x.toString().isNotEmpty).join(' • ')),leading:const CircleAvatar(child:Icon(Icons.person)),trailing:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.end,children:[Text(money(r['total_paisa'])),PopupMenuButton<String>(onSelected:(v){if(v=='edit')showCustomerDialog(context,widget.store.id,widget.bn,existing:r).then((_){load();});if(v=='history')Navigator.push(context,MaterialPageRoute(builder:(_)=>CustomerHistory(store:widget.store,customer:r,bn:widget.bn)));},itemBuilder:(_)=>[const PopupMenuItem(value:'history',child:Text('History')),const PopupMenuItem(value:'edit',child:Text('Edit'))],child:const Icon(Icons.more_vert))])));}))]);}
class CustomerHistory extends StatelessWidget{const CustomerHistory({super.key,required this.store,required this.customer,required this.bn});final StoreRecord store;final Map<String,Object?> customer;final bool bn;@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(customer['name'] as String)),body:FutureBuilder<List<Map<String,Object?>>>(future:AppDatabase.instance.deposits(store.id,customerId:customer['id'] as String),builder:(c,s){if(!s.hasData)return const Center(child:CircularProgressIndicator());return ListView(padding:const EdgeInsets.all(16),children:[Text(bn?'মোট জমা':'Total deposits',style:Theme.of(context).textTheme.titleMedium),Text(money(s.data!.fold<int>(0,(a,b)=>a+(b['amount_paisa'] as int))),style:Theme.of(context).textTheme.headlineMedium),const SizedBox(height:16),...s.data!.map((d)=>Card(child:ListTile(title:Text(money(d['amount_paisa'])),subtitle:Text(DateFormat('d MMM yyyy, hh:mm a').format(DateTime.parse(d['deposited_at'] as String))),trailing:Text(d['remarks'] as String))))]);}));}}

class AreasPage extends StatefulWidget{const AreasPage({super.key,required this.store,required this.bn});final StoreRecord store;final bool bn;@override State<AreasPage> createState()=>_AreasPageState();}
class _AreasPageState extends State<AreasPage>{List<Map<String,Object?>> rows=[];@override void initState(){super.initState();load();}Future<void> load()async{rows=await AppDatabase.instance.areas(widget.store.id);if(mounted)setState((){});}Future<void> edit([Map<String,Object?>? r])async{final c=TextEditingController(text:r?['name'] as String? ?? '');await showDialog(context:context,builder:(x)=>AlertDialog(title:Text(widget.bn?'এলাকার নাম':'Area name'),content:TextField(controller:c,decoration:const InputDecoration(border:OutlineInputBorder())),actions:[TextButton(onPressed:()=>Navigator.pop(x),child:const Text('Cancel')),FilledButton(onPressed:()async{if(c.text.trim().isEmpty)return;await AppDatabase.instance.saveArea(widget.store.id,c.text,id:r?['id'] as String?);if(x.mounted)Navigator.pop(x);load();},child:const Text('Save'))]));}@override Widget build(BuildContext context)=>Scaffold(backgroundColor:Colors.transparent,floatingActionButton:FloatingActionButton(onPressed:()=>edit(),child:const Icon(Icons.add)),body:rows.isEmpty?Center(child:Text(widget.bn?'এলাকা যোগ করুন':'Add your first area')):ListView(padding:const EdgeInsets.all(12),children:rows.map((r)=>Card(child:ListTile(leading:const Icon(Icons.location_on_outlined),title:Text(r['name'] as String),trailing:IconButton(onPressed:()=>edit(r),icon:const Icon(Icons.edit_outlined))))).toList());}}

class ReportsPage extends StatelessWidget{const ReportsPage({super.key,required this.store,required this.bn});final StoreRecord store;final bool bn;@override Widget build(BuildContext context)=>FutureBuilder<List<Map<String,Object?>>>(future:AppDatabase.instance.deposits(store.id),builder:(c,s){if(!s.hasData)return const Center(child:CircularProgressIndicator());final list=s.data!;final total=list.fold<int>(0,(a,b)=>a+(b['amount_paisa'] as int));return ListView(padding:const EdgeInsets.all(16),children:[Card(child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(store.name,style:Theme.of(context).textTheme.titleLarge),Text(bn?'জমার সারসংক্ষেপ':'Deposit summary'),const SizedBox(height:12),Text(bn?'মোট জমা':'Total deposits',style:Theme.of(context).textTheme.bodyMedium),Text(money(total),style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),Text('${list.length} ${bn?'টি লেনদেন':'transactions'}')]))),const SizedBox(height:12),Text(bn?'সাম্প্রতিক লেনদেন':'Transactions',style:Theme.of(context).textTheme.titleLarge),Row(children:[Expanded(child:OutlinedButton.icon(onPressed:()=>ReportExport.sharePdf(storeName:store.name,owner:store.ownerName,rows:list,bangla:bn),icon:const Icon(Icons.picture_as_pdf),label:Text(bn?'PDF শেয়ার':'Share PDF'))),const SizedBox(width:8),Expanded(child:OutlinedButton.icon(onPressed:()=>ReportExport.shareExcel(storeName:store.name,rows:list),icon:const Icon(Icons.table_chart),label:const Text('Excel')))]),const SizedBox(height:12),...list.map((d)=>Card(child:ListTile(title:Text(d['customer_name'] as String),subtitle:Text(DateFormat('d MMM yyyy').format(DateTime.parse(d['deposited_at'] as String))),trailing:Text(money(d['amount_paisa']))))) ]);}}

class SettingsPage extends StatelessWidget{const SettingsPage({super.key,required this.store,required this.bn,required this.dark,required this.onLanguage,required this.onTheme});final StoreRecord store;final bool bn,dark;final ValueChanged<bool> onLanguage,onTheme;@override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(16),children:[Card(child:ListTile(title:Text(store.name),subtitle:Text(store.ownerName.isEmpty?'Owner not set':store.ownerName),leading:const Icon(Icons.storefront))),Card(child:SwitchListTile(title:Text(bn?'বাংলা ভাষা':'Bangla language'),subtitle:Text(bn?'বাংলা / English':'English / Bangla'),value:bn,onChanged:onLanguage)),Card(child:SwitchListTile(title:Text(bn?'ডার্ক থিম':'Dark theme'),value:dark,onChanged:onTheme)),Card(child:ListTile(title:Text(bn?'মালিকের নাম পরিবর্তন':'Update proprietor name'),leading:const Icon(Icons.edit),onTap:()async{final c=TextEditingController(text:store.ownerName);await showDialog(context:context,builder:(x)=>AlertDialog(title:const Text('Owner name'),content:TextField(controller:c),actions:[TextButton(onPressed:()=>Navigator.pop(x),child:const Text('Cancel')),FilledButton(onPressed:()async{await AppDatabase.instance.updateOwner(store.id,c.text);if(x.mounted)Navigator.pop(x);},child:const Text('Save'))]));})),Card(child:ListTile(title:Text(bn?'স্টোর আইডি':'Store ID'),subtitle:SelectableText(store.id),leading:const Icon(Icons.fingerprint))) ]);}
