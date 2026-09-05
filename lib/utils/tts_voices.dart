// tts_voices.dart
// TTS 音色列表（仅包含支持中文的音色）。
//
// 参考：
// - MiniMax 系统音色: https://platform.minimaxi.com/docs/faq/system-voice-id
// - 豆包（火山引擎）音色: https://docs.volcengine.com/docs/6561/1257544?lang=zh
//
// ⚠️ 音色 ID 以官方文档为准；如有更新请对照文档补充/修正。

/// 单个音色
class TtsVoice {
  final String id; // 传给 TTS 接口的 voice_id / voice 参数
  final String name; // 界面显示名称

  const TtsVoice(this.id, this.name);
}

/// MiniMax 支持中文的系统音色
const List<TtsVoice> minimaxChineseVoices = [
  // 以下为官方文档列出的全部中文普通话系统音色 (基于表格序号1-58)
  TtsVoice('male-qn-qingse', '青涩青年音色'),
  TtsVoice('male-qn-jingying', '精英青年音色'),
  TtsVoice('male-qn-badao', '霸道青年音色'),
  TtsVoice('male-qn-daxuesheng', '青年大学生音色'), 
  TtsVoice('female-shaonv', '少女音色'),
  TtsVoice('female-yujie', '御姐音色'),
  TtsVoice('female-chengshu', '成熟女性音色'),
  TtsVoice('female-tianmei', '甜美女性音色'),
  // 精品音色 (beta版)
  TtsVoice('male-qn-qingse-jingpin', '青涩青年音色-beta'),
  TtsVoice('male-qn-jingying-jingpin', '精英青年音色-beta'),
  TtsVoice('male-qn-badao-jingpin', '霸道青年音色-beta'),
  TtsVoice('male-qn-daxuesheng-jingpin', '青年大学生音色-beta'),
  TtsVoice('female-shaonv-jingpin', '少女音色-beta'),
  TtsVoice('female-yujie-jingpin', '御姐音色-beta'),
  TtsVoice('female-chengshu-jingpin', '成熟女性音色-beta'),
  TtsVoice('female-tianmei-jingpin', '甜美女性音色-beta'),
  // 特殊角色与风格音色 (序号17-58)
  TtsVoice('clever_boy', '聪明男童'),
  TtsVoice('cute_boy', '可爱男童'),
  TtsVoice('lovely_girl', '萌萌女童'),
  TtsVoice('cartoon_pig', '卡通猪小琪'),
  TtsVoice('bingjiao_didi', '病娇弟弟'),
  TtsVoice('junlang_nanyou', '俊朗男友'),
  TtsVoice('chunzhen_xuedi', '纯真学弟'),
  TtsVoice('lengdan_xiongzhang', '冷淡学长'),
  TtsVoice('badao_shaoye', '霸道少爷'),
  TtsVoice('tianxin_xiaoling', '甜心小玲'),
  TtsVoice('qiaopi_mengmei', '俏皮萌妹'),
  TtsVoice('wumei_yujie', '妩媚御姐'),
  TtsVoice('diadia_xuemei', '嗲嗲学妹'),
  TtsVoice('danya_xuejie', '淡雅学姐'),
  TtsVoice('Chinese (Mandarin)_Reliable_Executive', '沉稳高管'),
  TtsVoice('Chinese (Mandarin)_News_Anchor', '新闻女声'),
  TtsVoice('Chinese (Mandarin)_Mature_Woman', '傲娇御姐'),
  TtsVoice('Chinese (Mandarin)_Unrestrained_Young_Man', '不羁青年'),
  TtsVoice('Arrogant_Miss', '嚣张小姐'),
  TtsVoice('Robot_Armor', '机械战甲'),
  TtsVoice('Chinese (Mandarin)_Kind-hearted_Antie', '热心大婶'),
  TtsVoice('Chinese (Mandarin)_HK_Flight_Attendant', '港普空姐'),
  TtsVoice('Chinese (Mandarin)_Humorous_Elder', '搞笑大爷'),
  TtsVoice('Chinese (Mandarin)_Gentleman', '温润男声'),
  TtsVoice('Chinese (Mandarin)_Warm_Bestie', '温暖闺蜜'),
  TtsVoice('Chinese (Mandarin)_Male_Announcer', '播报男声'),
  TtsVoice('Chinese (Mandarin)_Sweet_Lady', '甜美女声'),
  TtsVoice('Chinese (Mandarin)_Southern_Young_Man', '南方小哥'),
  TtsVoice('Chinese (Mandarin)_Wise_Women', '阅历姐姐'),
  TtsVoice('Chinese (Mandarin)_Gentle_Youth', '温润青年'),
  TtsVoice('Chinese (Mandarin)_Warm_Girl', '温暖少女'),
  TtsVoice('Chinese (Mandarin)_Kind-hearted_Elder', '花甲奶奶'),
  TtsVoice('Chinese (Mandarin)_Cute_Spirit', '憨憨萌兽'),
  TtsVoice('Chinese (Mandarin)_Radio_Host', '电台男主播'),
  TtsVoice('Chinese (Mandarin)_Lyrical_Voice', '抒情男声'),
  TtsVoice('Chinese (Mandarin)_Straightforward_Boy', '率真弟弟'),
  TtsVoice('Chinese (Mandarin)_Sincere_Adult', '真诚青年'),
  TtsVoice('Chinese (Mandarin)_Gentle_Senior', '温柔学姐'),
  TtsVoice('Chinese (Mandarin)_Stubborn_Friend', '嘴硬竹马'),
  TtsVoice('Chinese (Mandarin)_Crisp_Girl', '清脆少女'),
  TtsVoice('Chinese (Mandarin)_Pure-hearted_Boy', '清澈邻家弟弟'),
  TtsVoice('Chinese (Mandarin)_Soft_Girl', '柔和少女'),
];

/// 豆包（火山引擎）支持中文的音色
const List<TtsVoice> doubaoChineseVoices = [
  // 通用场景
  TtsVoice('zh_female_vv_uranus_bigtts', 'Vivi 2.0'),
  TtsVoice('zh_female_xiaohe_uranus_bigtts', '小何 2.0'),
  TtsVoice('zh_male_m191_uranus_bigtts', '云舟 2.0'),
  TtsVoice('zh_male_taocheng_uranus_bigtts', '小天 2.0'),
  TtsVoice('zh_male_liufei_uranus_bigtts', '刘飞 2.0'),
  TtsVoice('zh_female_sophie_uranus_bigtts', '魅力苏菲 2.0'),
  TtsVoice('zh_female_qingxinnvsheng_uranus_bigtts', '清新女声 2.0'),
  TtsVoice('zh_female_tianmeixiaoyuan_uranus_bigtts', '甜美小源 2.0'),
  TtsVoice('zh_female_tianmeitaozi_uranus_bigtts', '甜美桃子 2.0'),
  TtsVoice('zh_female_shuangkuaisisi_uranus_bigtts', '爽快思思 2.0'),
  TtsVoice('zh_female_linjianvhai_uranus_bigtts', '邻家女孩 2.0'),
  TtsVoice('zh_male_linjiananhai_uranus_bigtts', '邻家男孩 2.0'),
  TtsVoice('zh_male_ruyaqingnian_uranus_bigtts', '儒雅青年 2.0'),
  TtsVoice('zh_male_wennuanahu_uranus_bigtts', '温暖阿虎 2.0'),
  TtsVoice('zh_male_naiqimengwa_uranus_bigtts', '奶气萌娃 2.0'),
  TtsVoice('zh_female_popo_uranus_bigtts', '婆婆 2.0'),
  TtsVoice('zh_female_gaolengyujie_uranus_bigtts', '高冷御姐 2.0'),
  TtsVoice('zh_male_aojiaobazong_uranus_bigtts', '傲娇霸总 2.0'),
  TtsVoice('zh_male_lanyinmianbao_uranus_bigtts', '懒音绵宝 2.0'),
  TtsVoice('zh_male_fanjuanqingnian_uranus_bigtts', '反卷青年 2.0'),
  TtsVoice('zh_female_wenroushunv_uranus_bigtts', '温柔淑女 2.0'),
  TtsVoice('zh_male_huolixiaoge_uranus_bigtts', '活力小哥 2.0'),
  TtsVoice('zh_female_mengyatou_uranus_bigtts', '萌丫头 2.0'),
  TtsVoice('zh_female_tiexinnvsheng_uranus_bigtts', '贴心女声 2.0'),
  TtsVoice('zh_female_jitangmei_uranus_bigtts', '鸡汤妹妹 2.0'),
  TtsVoice('zh_male_cixingjieshuonan_uranus_bigtts', '磁性解说男声 2.0'),
  TtsVoice('zh_male_liangsangmengzai_uranus_bigtts', '亮嗓萌仔 2.0'),
  TtsVoice('zh_female_kailangjiejie_uranus_bigtts', '开朗姐姐 2.0'),
  TtsVoice('zh_male_gaolengchenwen_uranus_bigtts', '高冷沉稳 2.0'),
  TtsVoice('zh_male_shenyeboke_uranus_bigtts', '深夜播客 2.0'),
  TtsVoice('zh_female_jiaochuannv_uranus_bigtts', '娇喘女声 2.0'),
  TtsVoice('zh_male_kailangdidi_uranus_bigtts', '开朗弟弟 2.0'),
  TtsVoice('zh_female_ganmaodianyin_uranus_bigtts', '感冒电音姐姐 2.0'),
  TtsVoice('zh_female_chanmeinv_uranus_bigtts', '谄媚女声 2.0'),
  TtsVoice('zh_female_qinqienv_uranus_bigtts', '亲切女声 2.0'),
  TtsVoice('zh_male_kuailexiaodong_uranus_bigtts', '快乐小东 2.0'),
  TtsVoice('zh_male_kailangxuezhang_uranus_bigtts', '开朗学长 2.0'),
  TtsVoice('zh_male_youyoujunzi_uranus_bigtts', '悠悠君子 2.0'),
  TtsVoice('zh_female_wenjingmaomao_uranus_bigtts', '文静毛毛 2.0'),
  TtsVoice('zh_female_zhixingnv_uranus_bigtts', '知性女声 2.0'),
  TtsVoice('zh_male_qingshuangnanda_uranus_bigtts', '清爽男大 2.0'),
  TtsVoice('zh_male_yuanboxiaoshu_uranus_bigtts', '渊博小叔 2.0'),
  TtsVoice('zh_male_yangguangqingnian_uranus_bigtts', '阳光青年 2.0'),
  TtsVoice('zh_female_qingchezizi_uranus_bigtts', '清澈梓梓 2.0'),
  TtsVoice('zh_female_tianmeiyueyue_uranus_bigtts', '甜美悦悦 2.0'),
  TtsVoice('zh_female_xinlingjitang_uranus_bigtts', '心灵鸡汤 2.0'),
  TtsVoice('zh_male_wenrouxiaoge_uranus_bigtts', '温柔小哥 2.0'),
  TtsVoice('zh_female_roumeinvyou_uranus_bigtts', '柔美女友 2.0'),
  TtsVoice('zh_male_dongfanghaoran_uranus_bigtts', '东方浩然 2.0'),
  TtsVoice('zh_female_wenrouxiaoya_uranus_bigtts', '温柔小雅 2.0'),
  TtsVoice('zh_male_tiancaitongsheng_uranus_bigtts', '天才童声 2.0'),
  TtsVoice('zh_male_guanggaojieshuo_uranus_bigtts', '广告解说 2.0'),

  // 角色扮演场景
  TtsVoice('zh_female_cancan_uranus_bigtts', '知性灿灿 2.0'),
  TtsVoice('zh_female_sajiaoxuemei_uranus_bigtts', '撒娇学妹 2.0'),
  TtsVoice('zh_male_qingcang_uranus_bigtts', '擎苍 2.0'),
  TtsVoice('zh_male_xionger_uranus_bigtts', '熊二 2.0'),
  TtsVoice('zh_female_yingtaowanzi_uranus_bigtts', '樱桃丸子 2.0'),
  TtsVoice('zh_female_gufengshaoyu_uranus_bigtts', '古风少御 2.0'),
  TtsVoice('zh_male_baqiqingshu_uranus_bigtts', '霸气青叔 2.0'),
  TtsVoice('zh_male_lubanqihao_uranus_bigtts', '鲁班七号 2.0'),
  TtsVoice('zh_female_linxiao_uranus_bigtts', '林潇 2.0'),
  TtsVoice('zh_female_lingling_uranus_bigtts', '玲玲姐姐 2.0'),
  TtsVoice('zh_female_chunribu_uranus_bigtts', '春日部姐姐 2.0'),
  TtsVoice('zh_male_tangseng_uranus_bigtts', '唐僧 2.0'),
  TtsVoice('zh_male_zhuangzhou_uranus_bigtts', '庄周 2.0'),
  TtsVoice('zh_male_zhubajie_uranus_bigtts', '猪八戒 2.0'),
  TtsVoice('zh_female_nvleishen_uranus_bigtts', '女雷神 2.0'),
  TtsVoice('zh_female_wuzetian_uranus_bigtts', '武则天 2.0'),
  TtsVoice('zh_female_gujie_uranus_bigtts', '顾姐 2.0'),

  // 视频配音场景
  TtsVoice('zh_female_peiqi_uranus_bigtts', '佩奇猪 2.0'),
  TtsVoice('zh_male_shaonianzixin_uranus_bigtts', '少年梓辛 2.0'),
  TtsVoice('zh_male_sunwukong_uranus_bigtts', '猴哥 2.0'),
  TtsVoice('zh_male_dayi_uranus_bigtts', '大壹 2.0'),
  TtsVoice('zh_female_mizai_uranus_bigtts', '黑猫侦探社咪仔 2.0'),
  TtsVoice('zh_female_jitangnv_uranus_bigtts', '鸡汤女 2.0'),
  TtsVoice('zh_female_meilinvyou_uranus_bigtts', '魅力女友 2.0'),
  TtsVoice('zh_female_liuchangnv_uranus_bigtts', '流畅女声 2.0'),
  TtsVoice('zh_male_ruyayichen_uranus_bigtts', '儒雅逸辰 2.0'),
  TtsVoice('zh_male_xuanyijieshuo_uranus_bigtts', '悬疑解说 2.0'),
  TtsVoice('zh_female_zhishuaiyingzi_uranus_bigtts', '直率英子 2.0'),
  TtsVoice('zh_male_silang_uranus_bigtts', '四郎 2.0'),

  // 有声阅读场景
  TtsVoice('zh_female_xiaoxue_uranus_bigtts', '儿童绘本 2.0'),
  TtsVoice('zh_female_shaoergushi_uranus_bigtts', '少儿故事 2.0'),

  // 教育场景
  TtsVoice('zh_female_yingyujiaoxue_uranus_bigtts', 'Tina老师 2.0'),

  // 客服场景
  TtsVoice('zh_female_kefunvsheng_uranus_bigtts', '暖阳女声 2.0'),
];