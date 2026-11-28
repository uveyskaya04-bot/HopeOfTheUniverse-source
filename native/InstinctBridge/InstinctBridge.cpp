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
#pragma comment(lib,"bcrypt.lib")
struct Context { void* object; void* frame; void* result; int64_t callableId; };
static_assert(offsetof(Context,frame)==8 && offsetof(Context,callableId)==24);
using Callback=std::function<void(Context&,void*)>;
using Register=std::pair<int,int>(*)(const std::wstring&,Callback,Callback,void*);
using Find=void*(*)(void*,void*,const wchar_t*,bool);
using Ref=void**(*)(void*);
using Offset=int&(*)(void*);
using FieldName=std::wstring(*)(void*);
using FullName=std::wstring(*)(void*,void*);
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
static void note(const std::string& s){std::ofstream("Mods/GokuVisualPreview/instinct-bridge.log",std::ios::app)<<s<<'\n';}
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
static void run(const std::string& code){auto current=findNamedMod("GokuVisualPreview",0,0);if(!current)current=findNamedMod("GokuVisualPreview",1,1);if(!current)return;const auto lua=mainLua(current);if(!lua)throw std::runtime_error("Lua state unavailable");execute(lua,code);}
static void pre(Context& c,void*){
 if(GetCurrentThreadId()!=gameThread)return;
 callStack.push_back({});
 try{
  auto& call=callStack.back();call.object=c.object;call.property=getProperty(c.object,L"Invincible");if(call.property)call.before=boolGet(call.property,c.object,0);
  auto data=*locals(c.frame);if(!data)return;
  auto bytes=static_cast<uint8_t*>(data);int amount=*reinterpret_cast<int*>(bytes+amountOff);auto attacker=*reinterpret_cast<void**>(bytes+attackerOff);bool self=bytes[selfOff]!=0;
  std::wstring name=attacker?fullName(attacker,nullptr):L"";auto space=name.find(L' ');if(space!=std::wstring::npos)name=name.substr(space+1);
  run("if GokuInstinctNativePre then GokuInstinctNativePre("+std::to_string(reinterpret_cast<uintptr_t>(c.object))+","+quote(utf8(name))+","+std::to_string(amount)+","+(self?"true":"false")+") end");
  callStack.back().ran=true;
  if(callStack.back().property)callStack.back().restore=!callStack.back().before&&boolGet(callStack.back().property,c.object,0);
 }catch(const std::exception& e){note(std::string("PRE: ")+e.what());}catch(...){note("PRE: unknown exception");}
}
static void post(Context&,void*){
 if(GetCurrentThreadId()!=gameThread||callStack.empty())return;auto call=callStack.back();callStack.pop_back();if(!call.ran)return;
 try{run("if GokuInstinctNativePost then GokuInstinctNativePost() end");}catch(const std::exception& e){note(std::string("POST: ")+e.what());}catch(...){note("POST: unknown exception");}
 if(call.restore&&call.property&&call.object)boolSet(call.property,static_cast<uint8_t*>(call.object)+offset(call.property),call.before);
}
extern "C" __declspec(dllexport) int GokuInstinctInit(void* luaState){
 try{
  if(installed){run("GokuInstinctBridgeReady=true");return 0;}runtime=GetModuleHandleW(L"UE4SS.dll");if(!runtime)throw std::runtime_error("UE4SS not loaded");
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
  offset=bind<Offset>("?GetOffset_Internal@FProperty@Unreal@RC@@QEAAAEAHXZ");
  fieldName=bind<FieldName>("?GetName@FField@Unreal@RC@@QEAA?AV?$basic_string@_WU?$char_traits@_W@std@@V?$allocator@_W@2@@std@@XZ");
  fullName=bind<FullName>("?GetFullName@UObject@Unreal@RC@@QEBA?AV?$basic_string@_WU?$char_traits@_W@std@@V?$allocator@_W@2@@std@@PEAV123@@Z");
  getProperty=bind<GetProperty>("?GetPropertyByNameInChain@UObject@Unreal@RC@@QEAAPEAVFProperty@23@PEB_W@Z");
  boolGet=bind<BoolGet>("?GetPropertyValueInContainer@FBoolProperty@Unreal@RC@@QEAA_NPEBXH@Z");
  boolSet=bind<BoolSet>("?SetPropertyValue@FBoolProperty@Unreal@RC@@QEAAXPEAX_N@Z");
  const std::wstring path=L"/Game/AdvancedLocomotionV3/Blueprints/ALS_BaseCharacter.ALS_BaseCharacter_C:HealthMinus";
  auto function=find(nullptr,nullptr,path.c_str(),false);if(!function)throw std::runtime_error("HealthMinus not loaded");
  for(auto f=*children(function);f;f=*nextField(f)){auto name=fieldName(f);auto o=offset(f);if(name==L"HitAmount")amountOff=o;else if(name==L"AttackerRef")attackerOff=o;else if(name==L"Self Damage?")selfOff=o;}
  if(amountOff!=0||attackerOff!=16||selfOff!=24)throw std::runtime_error("Unexpected HealthMinus parameter layout");
  gameThread=GetCurrentThreadId();auto ids=registerHook(path,pre,post,nullptr);if(ids.first<=0||ids.second<=0)throw std::runtime_error("Script pre/post hook not registered");
  HMODULE selfModule;GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS|GET_MODULE_HANDLE_EX_FLAG_PIN,reinterpret_cast<LPCWSTR>(&GokuInstinctInit),&selfModule);
  installed=true;run("GokuInstinctBridgeReady=true");note("READY exact runtime hash; native script PRE/POST, validated parameter layout");
 }catch(const std::exception& e){note(std::string("INIT: ")+e.what());}catch(...){note("INIT: unknown exception");}
 return 0;
}
