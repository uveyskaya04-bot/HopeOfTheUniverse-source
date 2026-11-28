// Narrow Lua extension for the installed, hash-pinned official UE4SS build.
// Uses UE4SS's exported C++ script PRE/POST API, not Lua's post-only BP hook.
#define NOMINMAX
#include <windows.h>
#include <bcrypt.h>
#include <string>
#include <string_view>
#include <functional>
#include <utility>
#include <vector>
#include <fstream>
#include <stdexcept>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <cmath>
#include <sstream>
#include <iomanip>
#pragma comment(lib,"bcrypt.lib")
struct Context { void* object; void* frame; void* result; int64_t callableId; };
static_assert(offsetof(Context,frame)==8 && offsetof(Context,callableId)==24);
using Callback=std::function<void(Context&,void*)>;
using Register=std::pair<int,int>(*)(const std::wstring&,Callback,Callback,void*);
using Find=void*(*)(void*,void*,const wchar_t*,bool);
using Ref=void**(*)(void*);
using Offset=int&(*)(void*);
struct OpaqueField{};
using FieldName=std::wstring(OpaqueField::*)();
struct OpaqueObject{};
using FullName=std::wstring(OpaqueObject::*)(void*)const;
using FindMod=void*(*)(void*,int,int);
using FindNamedMod=void*(*)(std::string_view,int,int);
using MainLua=const void*(*)(const void*);
using Execute=void(*)(const void*,std::string_view);
static HMODULE runtime;static Register registerHook;static Find find;static Ref locals,children,nextField;static Offset offset;static FieldName fieldName;static FullName fullName;static FindMod findMod;static MainLua mainLua;static Execute execute;
static FindNamedMod findNamedMod;static void* mod;static bool installed=false;static DWORD gameThread=0;static int amountOff=-1,attackerOff=-1,selfOff=-1;
using GetProperty=void*(*)(void*,const wchar_t*);
using BoolGet=bool(*)(void*,const void*,int);
using BoolSet=void(*)(void*,void*,bool);
static GetProperty getProperty;static BoolGet boolGet;static BoolSet boolSet;
struct Call{bool ran=false;void* object=nullptr;void* property=nullptr;bool before=false;bool restore=false;};
static std::vector<Call> callStack;
template<class T>static T bind(const char* n){auto p=GetProcAddress(runtime,n);if(!p)throw std::runtime_error(n);return reinterpret_cast<T>(p);}
template<class T>static T bindMember(const char* n){auto p=GetProcAddress(runtime,n);if(!p)throw std::runtime_error(n);static_assert(sizeof(T)==sizeof(p));T result;std::memcpy(&result,&p,sizeof(result));return result;}
static std::wstring getFieldName(void* p){return (static_cast<OpaqueField*>(p)->*fieldName)();}
static std::wstring getFullName(void* p){return (static_cast<const OpaqueObject*>(p)->*fullName)(nullptr);}
static void note(const std::string& s){std::ofstream("Mods/GokuMod/health-reserve-bridge-v2.log",std::ios::app)<<s<<'\n';}
static std::string digest(const std::wstring& file){
 std::ifstream in(file,std::ios::binary);if(!in)throw std::runtime_error("Runtime hash input missing");
 BCRYPT_ALG_HANDLE alg=nullptr;BCRYPT_HASH_HANDLE hash=nullptr;
 if(BCryptOpenAlgorithmProvider(&alg,BCRYPT_SHA256_ALGORITHM,nullptr,0)<0)throw std::runtime_error("SHA256 provider");
 DWORD size=0,got=0;BCryptGetProperty(alg,BCRYPT_OBJECT_LENGTH,reinterpret_cast<PUCHAR>(&size),sizeof(size),&got,0);std::vector<UCHAR> object(size);
 if(BCryptCreateHash(alg,&hash,object.data(),size,nullptr,0,0)<0)throw std::runtime_error("SHA256 init");
 char buffer[65536];while(in){in.read(buffer,sizeof(buffer));auto n=in.gcount();if(n&&BCryptHashData(hash,reinterpret_cast<PUCHAR>(buffer),static_cast<ULONG>(n),0)<0)throw std::runtime_error("SHA256 data");}
 UCHAR bytes[32];auto result=BCryptFinishHash(hash,bytes,32,0);BCryptDestroyHash(hash);BCryptCloseAlgorithmProvider(alg,0);if(result<0)throw std::runtime_error("SHA256 finish");
 std::string s;for(auto b:bytes){char h[3];sprintf_s(h,"%02x",b);s+=h;}return s;
}
static std::string utf8(std::wstring s){auto n=WideCharToMultiByte(CP_UTF8,0,s.data(),static_cast<int>(s.size()),nullptr,0,nullptr,nullptr);std::string out(n,0);WideCharToMultiByte(CP_UTF8,0,s.data(),static_cast<int>(s.size()),out.data(),n,nullptr,nullptr);return out;}
static std::string quote(std::string_view s){std::string out="'";for(char c:s){if(c=='\\'||c=='\'')out+='\\';if(c=='\n')out+="\\n";else if(c=='\r')out+="\\r";else out+=c;}return out+"'";}
static void run(const std::string& code){auto current=findNamedMod("GokuMod",0,0);if(!current)current=findNamedMod("GokuMod",1,1);if(!current)return;const auto lua=mainLua(current);if(!lua)throw std::runtime_error("Lua state unavailable");execute(lua,code);}


static Ref frameNode,frameObject,frameCode,previousFrame;
using ScriptRef=void*(*)(void*);static ScriptRef scriptRef;
static bool doubleHealth=false;static Offset elementSize;
static void* uber=nullptr;static void* healthProperty=nullptr;static void* damageProperty=nullptr;
struct ScriptArray{uint8_t* data;int32_t num,max;};static_assert(sizeof(ScriptArray)==16);
struct Site{uint8_t* begin;uint8_t* end;};static std::vector<Site> sites;
struct MathCall{void* victim=nullptr;double a=0,b=0;bool eligible=false;};static std::vector<MathCall> mathCalls;
static void* field(void* fn,const wchar_t* wanted){int n=0;for(auto p=*children(fn);p&&n++<16384;p=*nextField(p))if(getFieldName(p)==wanted)return p;return nullptr;}
static uintptr_t pointerAt(uint8_t* p){uintptr_t v;std::memcpy(&v,p,8);return v;}
static void validateSites(void* math){
 auto view=static_cast<ScriptArray*>(scriptRef(uber));if(!view||!view->data||view->num<28||view->num>4000000||view->max<view->num||view->max>8000000)throw std::runtime_error("Invalid Blueprint bytecode array");
 sites.clear();
 for(int i=0;i+24<=view->num;i++){
  auto p=view->data+i;if(p[0]!=0x68||pointerAt(p+1)!=reinterpret_cast<uintptr_t>(math)||p[9]!=0x01||pointerAt(p+10)!=reinterpret_cast<uintptr_t>(healthProperty))continue;
  size_t length=0;
  if(i+28<=view->num&&p[18]==0x00&&pointerAt(p+19)==reinterpret_cast<uintptr_t>(damageProperty)&&p[27]==0x16)length=28;
  if(doubleHealth){double constant=0;if(i+28<=view->num){std::memcpy(&constant,p+19,8);if(p[18]==0x37&&constant==1.0&&p[27]==0x16)length=28;}}
  else{int constant=0;std::memcpy(&constant,p+19,4);if(p[18]==0x1D&&constant==1&&p[23]==0x16)length=24;}
  if(length)sites.push_back({p+9,p+length+1});
 }
 if(sites.size()!=2)throw std::runtime_error("Expected exactly two native HealthPlayer subtraction sites, got "+std::to_string(sites.size()));
 for(auto s:sites)note("VERIFIED damage bytecode site "+std::to_string(s.begin-view->data)+".."+std::to_string(s.end-view->data));
}
static void* victimAt(void* frame){
 for(int n=0;frame&&n<8;n++,frame=*previousFrame(frame)){
  if(*frameNode(frame)!=uber)continue;
  auto code=static_cast<uint8_t*>(*frameCode(frame));
  for(auto site:sites)if(reinterpret_cast<uintptr_t>(code)>=reinterpret_cast<uintptr_t>(site.begin)&&reinterpret_cast<uintptr_t>(code)<=reinterpret_cast<uintptr_t>(site.end))return *frameObject(frame);
 }
 return nullptr;
}
struct IntRestore{int* p;int before;~IntRestore(){if(p)*p=before;}};
static void subtractPre(Context& c,void*){
 if(GetCurrentThreadId()!=gameThread)return;MathCall call;
 try{
  call.victim=victimAt(c.frame);
  if(call.victim){
   auto hp=getProperty(call.victim,L"HealthPlayer");auto bytes=static_cast<uint8_t*>(*locals(c.frame));
   if(hp==healthProperty&&bytes&&offset(hp)>=0&&offset(hp)<=65536){
    call.a=doubleHealth?*reinterpret_cast<double*>(bytes):*reinterpret_cast<int*>(bytes);
    call.b=doubleHealth?*reinterpret_cast<double*>(bytes+8):*reinterpret_cast<int*>(bytes+4);
    auto current=doubleHealth?*reinterpret_cast<double*>(static_cast<uint8_t*>(call.victim)+offset(hp)):*reinterpret_cast<int*>(static_cast<uint8_t*>(call.victim)+offset(hp));
    call.eligible=std::isfinite(call.a)&&std::isfinite(call.b)&&call.b>0&&call.a>0&&call.a==current;
   }
  }
 }catch(...){call.eligible=false;}
 mathCalls.push_back(call);
}
static void subtractPost(Context& c,void*){
 if(GetCurrentThreadId()!=gameThread||mathCalls.empty())return;auto call=mathCalls.back();mathCalls.pop_back();if(!call.eligible||!c.result)return;
 try{
  const double original=call.a-call.b;
  if(!std::isfinite(original))return;
  if(!doubleHealth&&(original<INT_MIN||original>INT_MAX))return;
  const double actual=doubleHealth?*static_cast<double*>(c.result):*static_cast<int*>(c.result);
  if(actual!=original)return;
  const wchar_t* key=doubleHealth?L"HealthMaximumPlayer":L"HealthINT";
  auto signal=getProperty(call.victim,key);if(!signal||getFieldName(signal)!=key||elementSize(signal)!=(doubleHealth?8:4))return;
  auto si=offset(signal);if(si<0||si>65536)return;
  auto bytes=static_cast<uint8_t*>(call.victim)+si;
  struct ScratchRestore{uint8_t*p;uint8_t value[8];int size;~ScratchRestore(){std::memcpy(p,value,size);}} restore{bytes,{},doubleHealth?8:4};
  std::memcpy(restore.value,bytes,restore.size);
  if(doubleHealth)*reinterpret_cast<double*>(bytes)=-1.0;else *reinterpret_cast<int*>(bytes)=INT_MIN;
  std::ostringstream code;code<<std::setprecision(17)<<"if GokuReserveSubtract then GokuReserveSubtract("<<reinterpret_cast<uintptr_t>(call.victim)<<","<<call.a<<","<<call.b<<") end";
  run(code.str());
  double remaining=doubleHealth?*reinterpret_cast<double*>(bytes):*reinterpret_cast<int*>(bytes);
  if(std::isfinite(remaining)&&remaining>=0&&remaining<=call.b){if(doubleHealth)*static_cast<double*>(c.result)=call.a-remaining;else *static_cast<int*>(c.result)=static_cast<int>(call.a-remaining);}

 }catch(const std::exception& e){note(std::string("SUBTRACT: ")+e.what());}catch(...){note("SUBTRACT: unknown exception");}
}
static int fieldOffset(void* fn,const wchar_t* wanted){auto p=field(fn,wanted);return p?offset(p):-1;}
extern "C" __declspec(dllexport) int GokuReserveInit(void* luaState){
 try{
  if(installed){run(doubleHealth?"GokuReserveBridgeDouble=true;GokuReserveBridgeReady=true":"GokuReserveBridgeDouble=false;GokuReserveBridgeReady=true");return 0;}runtime=GetModuleHandleW(L"UE4SS.dll");if(!runtime)throw std::runtime_error("UE4SS not loaded");
  wchar_t file[32768];if(!GetModuleFileNameW(runtime,file,32768))throw std::runtime_error("UE4SS path");
  #ifndef GOKU_BRIDGE_TEST
  if(digest(file)!="cb67fcebf841a59c348b7c89b487d32d1808b83474d473b5473b11ac0ef56e7e")throw std::runtime_error("Unsupported UE4SS hash; bridge disabled");
  #endif
  findMod=bind<FindMod>("?find_lua_mod_by_lua_state@UE4SSProgram@RC@@SAPEAVLuaMod@2@PEAUlua_State@@W4IsInstalled@12@W4IsStarted@12@@Z");
  findNamedMod=bind<FindNamedMod>("?find_lua_mod_by_name@UE4SSProgram@RC@@SAPEAVLuaMod@2@V?$basic_string_view@DU?$char_traits@D@std@@@std@@W4IsInstalled@12@W4IsStarted@12@@Z");
  mainLua=bind<MainLua>("?main_lua@LuaMod@RC@@QEBAPEBVLua@LuaMadeSimple@2@XZ");
  execute=bind<Execute>("?execute_string@Lua@LuaMadeSimple@RC@@QEBAXV?$basic_string_view@DU?$char_traits@D@std@@@std@@@Z");
  mod=findMod(luaState,0,0);if(!mod)mod=findMod(luaState,1,1);if(!mod)throw std::runtime_error("Calling Lua mod not found");
  registerHook=bind<Register>("?RegisterHook@UObjectGlobals@Unreal@RC@@YA?AU?$pair@HH@std@@AEBV?$basic_string@_WU?$char_traits@_W@std@@V?$allocator@_W@2@@5@V?$function@$$A6AXAEAVUnrealScriptFunctionCallableContext@Unreal@RC@@PEAX@Z@5@1PEAX@Z");
  find=bind<Find>("?StaticFindObject_InternalSlow@UObjectGlobals@Unreal@RC@@YAPEAVUObject@23@PEAVUClass@23@PEAV423@PEB_W_N@Z");
  locals=bind<Ref>("?Locals@FFrame@Unreal@RC@@QEAAAEAPEAEXZ");
  children=bind<Ref>("?GetChildProperties@UStruct@Unreal@RC@@QEAAAEAPEAVFField@23@XZ");
  nextField=bind<Ref>("?GetNext@FField@Unreal@RC@@AEAAAEAPEAV123@XZ");
  elementSize=bind<Offset>("?GetElementSize@FProperty@Unreal@RC@@QEAAAEAHXZ");
  offset=bind<Offset>("?GetOffset_Internal@FProperty@Unreal@RC@@QEAAAEAHXZ");
  fieldName=bindMember<FieldName>("?GetName@FField@Unreal@RC@@QEAA?AV?$basic_string@_WU?$char_traits@_W@std@@V?$allocator@_W@2@@std@@XZ");
  fullName=bindMember<FullName>("?GetFullName@UObject@Unreal@RC@@QEBA?AV?$basic_string@_WU?$char_traits@_W@std@@V?$allocator@_W@2@@std@@PEAV123@@Z");
  getProperty=bind<GetProperty>("?GetPropertyByNameInChain@UObject@Unreal@RC@@QEAAPEAVFProperty@23@PEB_W@Z");
  boolGet=bind<BoolGet>("?GetPropertyValueInContainer@FBoolProperty@Unreal@RC@@QEAA_NPEBXH@Z");
  boolSet=bind<BoolSet>("?SetPropertyValue@FBoolProperty@Unreal@RC@@QEAAXPEAX_N@Z");

  frameNode=bind<Ref>("?Node@FFrame@Unreal@RC@@QEAAAEAPEAVUFunction@23@XZ");
  frameObject=bind<Ref>("?Object@FFrame@Unreal@RC@@QEAAAEAPEAVUObject@23@XZ");
  frameCode=bind<Ref>("?Code@FFrame@Unreal@RC@@QEAAAEAPEAEXZ");
  previousFrame=bind<Ref>("?PreviousFrame@FFrame@Unreal@RC@@QEAAAEAPEAU123@XZ");
  scriptRef=bind<ScriptRef>("?GetScript@UStruct@Unreal@RC@@QEAAAEAV?$TArray@EV?$TSizedDefaultAllocator@$0CA@@Unreal@RC@@@23@XZ");
  auto cls=find(nullptr,nullptr,L"/Game/AdvancedLocomotionV3/Blueprints/ALS_BaseCharacter.ALS_BaseCharacter_C",false);
  uber=find(nullptr,nullptr,L"/Game/AdvancedLocomotionV3/Blueprints/ALS_BaseCharacter.ALS_BaseCharacter_C:ExecuteUbergraph_ALS_BaseCharacter",false);
  if(!cls||!uber)throw std::runtime_error("Native damage metadata not loaded");
  healthProperty=field(cls,L"HealthPlayer");if(!healthProperty)throw std::runtime_error("HealthPlayer unavailable");
  int healthSize=elementSize(healthProperty);if(healthSize!=4&&healthSize!=8)throw std::runtime_error("Unsupported health width");doubleHealth=healthSize==8;
  auto math=find(nullptr,nullptr,doubleHealth?L"/Script/Engine.KismetMathLibrary:Subtract_DoubleDouble":L"/Script/Engine.KismetMathLibrary:Subtract_IntInt",false);
  damageProperty=field(uber,doubleHealth?L"CallFunc_Subtract_DoubleDouble_B_WideningCast":L"CallFunc_SelectInt_ReturnValue_1");
  if(!math||!damageProperty||elementSize(damageProperty)!=healthSize)throw std::runtime_error("Health damage field layout unavailable");
  if(fieldOffset(math,L"A")!=0||fieldOffset(math,L"B")!=healthSize||fieldOffset(math,L"ReturnValue")!=healthSize*2)throw std::runtime_error("Subtract parameter layout differs");
  validateSites(math);gameThread=GetCurrentThreadId();
  auto ids=registerHook(doubleHealth?L"/Script/Engine.KismetMathLibrary:Subtract_DoubleDouble":L"/Script/Engine.KismetMathLibrary:Subtract_IntInt",subtractPre,subtractPost,nullptr);
  if(ids.first<=0||ids.second<=0)throw std::runtime_error("Native subtraction hook unavailable");
  HMODULE selfModule;GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS|GET_MODULE_HANDLE_EX_FLAG_PIN,reinterpret_cast<LPCWSTR>(&GokuReserveInit),&selfModule);
  installed=true;run(doubleHealth?"GokuReserveBridgeDouble=true;GokuReserveBridgeReady=true":"GokuReserveBridgeDouble=false;GokuReserveBridgeReady=true");note(std::string("READY V3 ")+(doubleHealth?"double":"int32")+" health; exact runtime hash; two verified damage sites; NO Blueprint hook required");
 }catch(const std::exception& e){note(std::string("INIT: ")+e.what());}catch(...){note("INIT: unknown exception");}
 return 0;
}
