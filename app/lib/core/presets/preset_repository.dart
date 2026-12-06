import 'dart:convert';

import 'package:flutter/services.dart';

class ServicePreset {
  const ServicePreset({
    required this.key,
    required this.name,
    required this.icon,
    required this.color,
    required this.price,
    required this.currency,
    required this.unit,
    required this.count,
    required this.category,
    this.url = '',
    this.suggestedTiers = const [],
  });

  factory ServicePreset.fromJson(Map<String, dynamic> json) {
    return ServicePreset(
      key: json['key'] as String,
      name: json['name'] as String,
      icon: (json['icon'] as String?) ?? 'credit_card',
      color: (json['color'] as String?) ?? '#007AFF',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      currency: (json['currency'] as String?) ?? 'CNY',
      unit: (json['unit'] as String?) ?? 'month',
      count: (json['count'] as int?) ?? 1,
      category: (json['category'] as String?) ?? 'other',
      url: (json['url'] as String?) ?? '',
      suggestedTiers: (json['tiers'] as List?)
              ?.map((e) => e.toString())
              .toList(growable: false) ??
          const [],
    );
  }

  final String key;
  final String name;
  final String icon;
  final String color;
  final double price;
  final String currency;
  final String unit;
  final int count;
  final String category;
  final String url;
  final List<String> suggestedTiers;
}

class PresetRepository {
  PresetRepository._();

  static List<ServicePreset>? _cached;

  /// Synchronous built-in presets so Add Subscription displays templates immediately on Frame 1.
  static const List<ServicePreset> builtInPresets = [
    ServicePreset(key: 'chatgpt', name: 'ChatGPT Plus', icon: 'sparkles', color: '#10A37F', price: 20.0, currency: 'USD', unit: 'month', count: 1, category: 'ai', url: 'https://chatgpt.com'),
    ServicePreset(key: 'claude', name: 'Claude Pro', icon: 'brain', color: '#D97757', price: 20.0, currency: 'USD', unit: 'month', count: 1, category: 'ai', url: 'https://claude.ai'),
    ServicePreset(key: 'gemini', name: 'Google AI Pro (Google One)', icon: 'sparkles', color: '#4285F4', price: 199.0, currency: 'USD', unit: 'year', count: 1, category: 'ai', url: 'https://one.google.com'),
    ServicePreset(key: 'cursor', name: 'Cursor Pro', icon: 'code', color: '#1F2937', price: 20.0, currency: 'USD', unit: 'month', count: 1, category: 'ai', url: 'https://cursor.com'),
    ServicePreset(key: 'copilot', name: 'GitHub Copilot', icon: 'code', color: '#24292F', price: 10.0, currency: 'USD', unit: 'month', count: 1, category: 'ai', url: 'https://github.com/settings/copilot'),
    ServicePreset(key: 'midjourney', name: 'Midjourney', icon: 'palette', color: '#5865F2', price: 10.0, currency: 'USD', unit: 'month', count: 1, category: 'ai', url: 'https://www.midjourney.com'),
    ServicePreset(key: 'perplexity', name: 'Perplexity Pro', icon: 'search', color: '#20808D', price: 20.0, currency: 'USD', unit: 'month', count: 1, category: 'ai', url: 'https://www.perplexity.ai'),
    ServicePreset(key: 'deepseek', name: 'DeepSeek API / 会员', icon: 'sparkles', color: '#4D6BFE', price: 50.0, currency: 'CNY', unit: 'month', count: 1, category: 'ai', url: 'https://www.deepseek.com'),
    ServicePreset(key: 'kimi', name: 'Kimi 智能助手', icon: 'sparkles', color: '#1D1D1F', price: 49.0, currency: 'CNY', unit: 'month', count: 1, category: 'ai', url: 'https://kimi.moonshot.cn'),
    ServicePreset(key: 'doubao', name: '豆包 AI', icon: 'sparkles', color: '#3B82F6', price: 30.0, currency: 'CNY', unit: 'month', count: 1, category: 'ai', url: 'https://www.doubao.com'),
    ServicePreset(key: 'notion', name: 'Notion Plus', icon: 'doc', color: '#191919', price: 10.0, currency: 'USD', unit: 'month', count: 1, category: 'tools', url: 'https://www.notion.so'),
    ServicePreset(key: 'raycast', name: 'Raycast Pro', icon: 'bolt', color: '#FF6363', price: 8.0, currency: 'USD', unit: 'month', count: 1, category: 'tools', url: 'https://www.raycast.com'),
    ServicePreset(key: 'setapp', name: 'Setapp', icon: 'apps', color: '#E5A93B', price: 9.99, currency: 'USD', unit: 'month', count: 1, category: 'tools', url: 'https://setapp.com'),
    ServicePreset(key: 'wps', name: 'WPS 超级会员', icon: 'doc', color: '#EB3323', price: 148.0, currency: 'CNY', unit: 'year', count: 1, category: 'tools', url: 'https://vip.wps.cn', suggestedTiers: ['超级会员 Pro', '超级会员', 'WPS 会员']),
    ServicePreset(key: 'feishu', name: '飞书个人版 / 会员', icon: 'apps', color: '#3370FF', price: 29.0, currency: 'CNY', unit: 'month', count: 1, category: 'tools', url: 'https://www.feishu.cn'),
    ServicePreset(key: 'yuque', name: '语雀会员', icon: 'doc', color: '#00B96B', price: 99.0, currency: 'CNY', unit: 'year', count: 1, category: 'tools', url: 'https://www.yuque.com'),
    ServicePreset(key: 'adobe_cc', name: 'Adobe Creative Cloud', icon: 'palette', color: '#FF0000', price: 59.99, currency: 'USD', unit: 'month', count: 1, category: 'tools', url: 'https://www.adobe.com'),
    ServicePreset(key: '1password', name: '1Password', icon: 'lock', color: '#0572EC', price: 35.88, currency: 'USD', unit: 'year', count: 1, category: 'security', url: 'https://1password.com'),
    ServicePreset(key: 'bitwarden', name: 'Bitwarden Premium', icon: 'lock', color: '#175DDC', price: 10.0, currency: 'USD', unit: 'year', count: 1, category: 'security', url: 'https://bitwarden.com'),
    ServicePreset(key: 'proton', name: 'Proton Unlimited', icon: 'lock', color: '#6D4AFF', price: 9.99, currency: 'EUR', unit: 'month', count: 1, category: 'security', url: 'https://proton.me'),
    ServicePreset(key: 'tailscale', name: 'Tailscale', icon: 'globe', color: '#4B5563', price: 0.0, currency: 'USD', unit: 'month', count: 1, category: 'security', url: 'https://tailscale.com'),
    ServicePreset(key: 'icloud_50', name: 'iCloud+ 50GB', icon: 'cloud', color: '#007AFF', price: 6.0, currency: 'CNY', unit: 'month', count: 1, category: 'cloud', url: 'https://www.icloud.com'),
    ServicePreset(key: 'icloud_200', name: 'iCloud+ 200GB', icon: 'cloud', color: '#007AFF', price: 21.0, currency: 'CNY', unit: 'month', count: 1, category: 'cloud', url: 'https://www.icloud.com'),
    ServicePreset(key: 'icloud_2tb', name: 'iCloud+ 2TB', icon: 'cloud', color: '#007AFF', price: 68.0, currency: 'CNY', unit: 'month', count: 1, category: 'cloud', url: 'https://www.icloud.com'),
    ServicePreset(key: 'google_one', name: 'Google One 200GB', icon: 'cloud', color: '#34A853', price: 2.99, currency: 'USD', unit: 'month', count: 1, category: 'cloud', url: 'https://one.google.com'),
    ServicePreset(key: 'onedrive', name: 'Microsoft 365 个人版', icon: 'cloud', color: '#0078D4', price: 398.0, currency: 'CNY', unit: 'year', count: 1, category: 'cloud', url: 'https://www.microsoft.com'),
    ServicePreset(key: 'baidu_pan', name: '百度网盘 SVIP', icon: 'cloud', color: '#2979FF', price: 25.0, currency: 'CNY', unit: 'month', count: 1, category: 'cloud', url: 'https://pan.baidu.com', suggestedTiers: ['SVIP', 'VIP']),
    ServicePreset(key: 'quark_pan', name: '夸克网盘 SVIP', icon: 'cloud', color: '#4F46E5', price: 20.0, currency: 'CNY', unit: 'month', count: 1, category: 'cloud', url: 'https://pan.quark.cn', suggestedTiers: ['SVIP', 'VIP']),
    ServicePreset(key: 'aliyun_pan', name: '阿里云盘会员', icon: 'cloud', color: '#6366F1', price: 18.0, currency: 'CNY', unit: 'month', count: 1, category: 'cloud', url: 'https://www.alipan.com'),
    ServicePreset(key: 'jianguoyun', name: '坚果云专业版', icon: 'cloud', color: '#3B82F6', price: 199.0, currency: 'CNY', unit: 'year', count: 1, category: 'cloud', url: 'https://www.jianguoyun.com'),
    ServicePreset(key: 'dropbox', name: 'Dropbox Plus', icon: 'cloud', color: '#0061FF', price: 11.99, currency: 'USD', unit: 'month', count: 1, category: 'cloud', url: 'https://www.dropbox.com'),
    ServicePreset(key: 'netflix', name: 'Netflix 高级', icon: 'film', color: '#E50914', price: 93.0, currency: 'HKD', unit: 'month', count: 1, category: 'entertainment', url: 'https://www.netflix.com'),
    ServicePreset(key: 'youtube', name: 'YouTube Premium', icon: 'play', color: '#FF0000', price: 13.99, currency: 'USD', unit: 'month', count: 1, category: 'entertainment', url: 'https://www.youtube.com'),
    ServicePreset(key: 'disney', name: 'Disney+', icon: 'film', color: '#113CCF', price: 73.0, currency: 'HKD', unit: 'month', count: 1, category: 'entertainment', url: 'https://www.disneyplus.com'),
    ServicePreset(key: 'apple_one', name: 'Apple One', icon: 'apps', color: '#1D1D1F', price: 19.95, currency: 'USD', unit: 'month', count: 1, category: 'entertainment', url: 'https://www.apple.com'),
    ServicePreset(key: 'bilibili', name: '哔哩哔哩大会员', icon: 'tv', color: '#FB7299', price: 25.0, currency: 'CNY', unit: 'month', count: 1, category: 'entertainment', url: 'https://www.bilibili.com', suggestedTiers: ['电视大会员', '大会员']),
    ServicePreset(key: 'iqiyi', name: '爱奇艺黄金VIP', icon: 'tv', color: '#00BE06', price: 25.0, currency: 'CNY', unit: 'month', count: 1, category: 'entertainment', url: 'https://www.iqiyi.com', suggestedTiers: ['星钻 VIP', '白金 VIP', '黄金 VIP']),
    ServicePreset(key: 'tencent_video', name: '腾讯视频 VIP', icon: 'tv', color: '#FF6A00', price: 25.0, currency: 'CNY', unit: 'month', count: 1, category: 'entertainment', url: 'https://v.qq.com', suggestedTiers: ['SVIP 家庭卡', 'SVIP', 'VIP']),
    ServicePreset(key: 'youku', name: '优酷 VIP', icon: 'tv', color: '#00A0E9', price: 25.0, currency: 'CNY', unit: 'month', count: 1, category: 'entertainment', url: 'https://www.youku.com', suggestedTiers: ['SVIP', 'VIP']),
    ServicePreset(key: 'mango_tv', name: '芒果 TV 会员', icon: 'tv', color: '#FF7013', price: 22.0, currency: 'CNY', unit: 'month', count: 1, category: 'entertainment', url: 'https://www.mgtv.com'),
    ServicePreset(key: 'spotify', name: 'Spotify Premium', icon: 'music', color: '#1DB954', price: 68.0, currency: 'HKD', unit: 'month', count: 1, category: 'music-reading', url: 'https://www.spotify.com'),
    ServicePreset(key: 'apple_music', name: 'Apple Music', icon: 'music', color: '#FA243C', price: 11.0, currency: 'CNY', unit: 'month', count: 1, category: 'music-reading', url: 'https://music.apple.com'),
    ServicePreset(key: 'netease_music', name: '网易云音乐黑胶 VIP', icon: 'music', color: '#D43C33', price: 15.0, currency: 'CNY', unit: 'month', count: 1, category: 'music-reading', url: 'https://music.163.com', suggestedTiers: ['黑胶 SVIP', '黑胶 VIP']),
    ServicePreset(key: 'qq_music', name: 'QQ 音乐绿钻', icon: 'music', color: '#31C27C', price: 15.0, currency: 'CNY', unit: 'month', count: 1, category: 'music-reading', url: 'https://y.qq.com', suggestedTiers: ['超级会员 SVIP', '绿钻豪华版']),
    ServicePreset(key: 'kugou_music', name: '酷狗音乐豪华 VIP', icon: 'music', color: '#00A9FF', price: 15.0, currency: 'CNY', unit: 'month', count: 1, category: 'music-reading', url: 'https://www.kugou.com', suggestedTiers: ['超级 VIP', '豪华 VIP']),
    ServicePreset(key: 'qishui_music', name: '汽水音乐 VIP', icon: 'music', color: '#16C79A', price: 8.0, currency: 'CNY', unit: 'month', count: 1, category: 'music-reading', url: 'https://music.douyin.com'),
    ServicePreset(key: 'weread', name: '微信读书付费会员', icon: 'book', color: '#07C160', price: 19.0, currency: 'CNY', unit: 'month', count: 1, category: 'music-reading', url: 'https://weread.qq.com'),
    ServicePreset(key: 'qq_read', name: 'QQ 阅读会员', icon: 'book', color: '#1E88E5', price: 18.0, currency: 'CNY', unit: 'month', count: 1, category: 'music-reading', url: 'https://book.qq.com'),
    ServicePreset(key: 'qidian_read', name: '起点读书会员', icon: 'book', color: '#D32F2F', price: 18.0, currency: 'CNY', unit: 'month', count: 1, category: 'music-reading', url: 'https://www.qidian.com'),
    ServicePreset(key: 'ximalaya', name: '喜马拉雅 VIP', icon: 'music', color: '#F86442', price: 25.0, currency: 'CNY', unit: 'month', count: 1, category: 'music-reading', url: 'https://www.ximalaya.com'),
    ServicePreset(key: '88vip', name: '淘宝 88VIP', icon: 'bag', color: '#FF5000', price: 88.0, currency: 'CNY', unit: 'year', count: 1, category: 'shopping', url: 'https://www.taobao.com'),
    ServicePreset(key: 'jd_plus', name: '京东 PLUS 会员', icon: 'bag', color: '#E1251B', price: 99.0, currency: 'CNY', unit: 'year', count: 1, category: 'shopping', url: 'https://www.jd.com'),
    ServicePreset(key: 'hema_diamond', name: '盒马 X 会员 (钻石卡)', icon: 'bag', color: '#00A8FF', price: 658.0, currency: 'CNY', unit: 'year', count: 1, category: 'shopping', url: 'https://www.freshippo.com', suggestedTiers: ['钻石卡', '黄金卡']),
    ServicePreset(key: 'pdd_month_card', name: '拼多多省钱月卡', icon: 'bag', color: '#E02E24', price: 5.9, currency: 'CNY', unit: 'month', count: 1, category: 'shopping', url: 'https://www.pinduoduo.com'),
    ServicePreset(key: 'amazon_prime', name: 'Amazon Prime', icon: 'bag', color: '#00A8E1', price: 14.99, currency: 'USD', unit: 'month', count: 1, category: 'shopping', url: 'https://www.amazon.com'),
    ServicePreset(key: 'meituan', name: '美团神会员', icon: 'bag', color: '#FFC300', price: 15.0, currency: 'CNY', unit: 'month', count: 1, category: 'shopping', url: 'https://www.meituan.com'),
    ServicePreset(key: 'eleme', name: '饿了么超级吃货卡', icon: 'bag', color: '#0091FF', price: 15.0, currency: 'CNY', unit: 'month', count: 1, category: 'shopping', url: 'https://www.ele.me'),
    ServicePreset(key: 'sams_club', name: '山姆会员商店', icon: 'bag', color: '#0067A0', price: 260.0, currency: 'CNY', unit: 'year', count: 1, category: 'shopping', url: 'https://www.samsclub.cn'),
    ServicePreset(key: 'costco', name: 'Costco 开市客会员', icon: 'bag', color: '#E31837', price: 299.0, currency: 'CNY', unit: 'year', count: 1, category: 'shopping', url: 'https://www.costco.com.cn'),
    ServicePreset(key: 'ps_plus', name: 'PlayStation Plus', icon: 'game', color: '#003087', price: 425.0, currency: 'HKD', unit: 'year', count: 1, category: 'gaming', url: 'https://www.playstation.com'),
    ServicePreset(key: 'xbox_gp', name: 'Xbox Game Pass', icon: 'game', color: '#107C10', price: 79.0, currency: 'HKD', unit: 'month', count: 1, category: 'gaming', url: 'https://www.xbox.com'),
    ServicePreset(key: 'nintendo', name: 'Nintendo Switch Online', icon: 'game', color: '#E60012', price: 155.0, currency: 'HKD', unit: 'year', count: 1, category: 'gaming', url: 'https://www.nintendo.com'),
    ServicePreset(key: 'uu_booster', name: '网易 UU 加速器', icon: 'bolt', color: '#22C55E', price: 30.0, currency: 'CNY', unit: 'month', count: 1, category: 'gaming', url: 'https://uu.163.com'),
    ServicePreset(key: 'dnf_mobile_black_diamond', name: '地下城与勇士:起源 黑钻', icon: 'game', color: '#6D28D9', price: 30.0, currency: 'CNY', unit: 'month', count: 1, category: 'gaming', url: 'https://mdnf.qq.com'),
    ServicePreset(key: 'genshin_welkin', name: '原神 月卡 (空月祝福)', icon: 'game', color: '#3B82F6', price: 30.0, currency: 'CNY', unit: 'day', count: 30, category: 'gaming', url: 'https://ys.mihoyo.com'),
    ServicePreset(key: 'hsr_express_pass', name: '崩坏：星穹铁道 列车补给凭证', icon: 'game', color: '#4F46E5', price: 30.0, currency: 'CNY', unit: 'day', count: 30, category: 'gaming', url: 'https://sr.mihoyo.com'),
    ServicePreset(key: 'zzz_inter_knot', name: '绝区零 绳网会员', icon: 'game', color: '#F59E0B', price: 30.0, currency: 'CNY', unit: 'day', count: 30, category: 'gaming', url: 'https://zzz.mihoyo.com'),
    ServicePreset(key: 'tencent_cvm', name: '腾讯云服务器 CVM', icon: 'server', color: '#0052D9', price: 68.0, currency: 'CNY', unit: 'month', count: 1, category: 'network', url: 'https://cloud.tencent.com'),
    ServicePreset(key: 'tencent_domain', name: '腾讯云域名 / DNSPod', icon: 'globe', color: '#0052D9', price: 55.0, currency: 'CNY', unit: 'year', count: 1, category: 'network', url: 'https://www.dnspod.cn'),
    ServicePreset(key: 'aliyun_ecs', name: '阿里云轻量服务器', icon: 'server', color: '#FF6A00', price: 68.0, currency: 'CNY', unit: 'year', count: 1, category: 'network', url: 'https://www.aliyun.com'),
    ServicePreset(key: 'cloudflare_domain', name: 'Cloudflare 域名续费', icon: 'globe', color: '#F38020', price: 10.44, currency: 'USD', unit: 'year', count: 1, category: 'network', url: 'https://dash.cloudflare.com'),
    ServicePreset(key: 'mobile_plan', name: '手机话费套餐', icon: 'phone', color: '#0EA5E9', price: 59.0, currency: 'CNY', unit: 'month', count: 1, category: 'telecom', url: ''),
    ServicePreset(key: 'broadband', name: '家庭宽带', icon: 'wifi', color: '#0284C7', price: 100.0, currency: 'CNY', unit: 'month', count: 1, category: 'telecom', url: ''),
    ServicePreset(key: 'china_telecom_monthly', name: '中国电信 手机月租', icon: 'phone', color: '#0066B3', price: 59.0, currency: 'CNY', unit: 'month', count: 1, category: 'telecom', url: 'https://www.189.cn'),
    ServicePreset(key: 'china_telecom_family', name: '中国电信 家庭套餐 (包年)', icon: 'wifi', color: '#0066B3', price: 1299.0, currency: 'CNY', unit: 'year', count: 1, category: 'telecom', url: 'https://www.189.cn'),
    ServicePreset(key: 'china_mobile_monthly', name: '中国移动 手机月租', icon: 'phone', color: '#0085D0', price: 59.0, currency: 'CNY', unit: 'month', count: 1, category: 'telecom', url: 'https://www.10086.cn'),
    ServicePreset(key: 'china_mobile_family', name: '中国移动 家庭套餐 (包年)', icon: 'wifi', color: '#0085D0', price: 999.0, currency: 'CNY', unit: 'year', count: 1, category: 'telecom', url: 'https://www.10086.cn'),
    ServicePreset(key: 'china_unicom_monthly', name: '中国联通 手机月租', icon: 'phone', color: '#E60012', price: 39.0, currency: 'CNY', unit: 'month', count: 1, category: 'telecom', url: 'https://www.10010.com'),
    ServicePreset(key: 'china_unicom_family', name: '中国联通 家庭套餐 (包年)', icon: 'wifi', color: '#E60012', price: 999.0, currency: 'CNY', unit: 'year', count: 1, category: 'telecom', url: 'https://www.10010.com'),
    ServicePreset(key: 'kfc_dashen', name: '肯德基 KFC 大神卡', icon: 'dining', color: '#E4002B', price: 38.0, currency: 'CNY', unit: 'month', count: 3, category: 'dining', url: 'https://www.kfc.com.cn'),
    ServicePreset(key: 'mcdonalds_ohcard', name: '麦当劳 麦金卡', icon: 'dining', color: '#FFC72C', price: 29.0, currency: 'CNY', unit: 'month', count: 1, category: 'dining', url: 'https://www.mcdonalds.com.cn'),
    ServicePreset(key: 'burger_king_card', name: '汉堡王 国王卡', icon: 'dining', color: '#D62300', price: 19.9, currency: 'CNY', unit: 'month', count: 1, category: 'dining', url: 'https://www.bkchina.cn'),
    ServicePreset(key: 'pizzahut_card', name: '必胜客 尊享卡', icon: 'dining', color: '#C8102E', price: 99.0, currency: 'CNY', unit: 'year', count: 1, category: 'dining', url: 'https://www.pizzahut.com.cn'),
    ServicePreset(key: 'luckin_coffee', name: '瑞幸咖啡 自由卡', icon: 'dining', color: '#0022AB', price: 9.9, currency: 'CNY', unit: 'month', count: 1, category: 'dining', url: 'https://www.luckincoffee.com'),
    ServicePreset(key: 'leo_fitness', name: '乐刻运动健身卡', icon: 'fitness', color: '#FF6B00', price: 199.0, currency: 'CNY', unit: 'month', count: 1, category: 'fitness', url: 'https://www.leoao.com', suggestedTiers: ['全国通卡', '城市通卡', '单店月卡']),
    ServicePreset(key: 'keep', name: 'Keep 会员', icon: 'fitness', color: '#23B891', price: 19.0, currency: 'CNY', unit: 'month', count: 1, category: 'fitness', url: 'https://www.gotokeep.com'),
    ServicePreset(key: 'xunji', name: '训记 Pro 会员', icon: 'fitness', color: '#111827', price: 18.0, currency: 'CNY', unit: 'month', count: 1, category: 'fitness', url: 'https://xunjiapp.cn'),
    ServicePreset(key: 'zhihu', name: '知乎盐选会员', icon: 'book', color: '#0066FF', price: 19.0, currency: 'CNY', unit: 'month', count: 1, category: 'social', url: 'https://www.zhihu.com'),
    ServicePreset(key: 'hupu_vip', name: '虎扑会员', icon: 'social', color: '#C8161D', price: 18.0, currency: 'CNY', unit: 'month', count: 1, category: 'social', url: 'https://www.hupu.com'),
    ServicePreset(key: 'tieba_vip', name: '百度贴吧 超级会员', icon: 'social', color: '#3385FF', price: 15.0, currency: 'CNY', unit: 'month', count: 1, category: 'social', url: 'https://tieba.baidu.com', suggestedTiers: ['超级会员', '皇冠会员']),
    ServicePreset(key: 'weibo_vip', name: '微博会员', icon: 'social', color: '#E6162D', price: 15.0, currency: 'CNY', unit: 'month', count: 1, category: 'social', url: 'https://weibo.com', suggestedTiers: ['SVIP', 'VVIP', 'VIP']),
  ];

  static Future<List<ServicePreset>> loadAll() async {
    if (_cached != null) return _cached!;
    try {
      final raw = await rootBundle.loadString('assets/data/presets.json');
      final decoded = jsonDecode(raw) as List<dynamic>;
      final parsed = decoded
          .map((e) => ServicePreset.fromJson(e as Map<String, dynamic>))
          .toList(growable: false);
      if (parsed.isNotEmpty) {
        _cached = parsed;
        return _cached!;
      }
    } catch (_) {}
    _cached = builtInPresets;
    return _cached!;
  }

  /// Ordered preset categories with immediate bilingual fallback labels so
  /// Frame 1 renders category chips before Drift streams finish loading.
  static const List<(String key, String zhLabel, String enLabel)>
      presetCategories = [
    ('ai', 'AI 服务', 'AI Services'),
    ('tools', '效率与工具', 'Productivity'),
    ('security', '安全与隐私', 'Security'),
    ('cloud', '云存储与网盘', 'Cloud Storage'),
    ('entertainment', '视频与流媒体', 'Streaming'),
    ('music-reading', '音乐与阅读', 'Music & Reading'),
    ('shopping', '电商与生活会员', 'Shopping & Life'),
    ('gaming', '游戏与加速', 'Gaming'),
    ('network', '服务器与域名', 'Servers & Domains'),
    ('telecom', '通讯与宽带', 'Telecom'),
    ('dining', '餐饮与快餐', 'Dining'),
    ('fitness', '运动与健身', 'Fitness'),
    ('social', '社交与社区', 'Social'),
  ];

  static const Map<String, List<String>> presetAliases = {
    'chatgpt': ['gpt', 'openai', 'chatgpt', 'ai'],
    'claude': ['claude', 'anthropic'],
    'gemini': ['gemini', 'google', '谷歌'],
    'cursor': ['cursor', 'ide'],
    'copilot': ['github', 'copilot'],
    'midjourney': ['mj', 'midjourney', '绘图'],
    'perplexity': ['perplexity', 'pplx'],
    'deepseek': ['ds', '深度求索', 'deepseek'],
    'kimi': ['kimi', '月之暗面', 'moonshot'],
    'doubao': ['豆包', 'db', '字节', 'doubao'],
    'notion': ['notion', '笔记'],
    'raycast': ['raycast', 'rc'],
    'setapp': ['setapp'],
    'wps': ['wps', '金山', '办公'],
    'feishu': ['飞书', 'fs', 'feishu', 'lark'],
    'yuque': ['语雀', 'yq', 'yuque'],
    'adobe_cc': ['adobe', 'ps', 'cc', 'photoshop'],
    '1password': ['1p', '1password', '密码'],
    'bitwarden': ['bitwarden', 'bw', '密码'],
    'proton': ['proton', 'vpn', 'mail'],
    'tailscale': ['tailscale', 'ts', '组网'],
    'icloud_50': ['苹果', 'icloud', '云空间', 'apple', '50g'],
    'icloud_200': ['苹果', 'icloud', '云空间', 'apple', '200g'],
    'icloud_2tb': ['苹果', 'icloud', '云空间', 'apple', '2t', '2tb'],
    'google_one': ['google one', '谷歌网盘'],
    'onedrive': ['微软', 'office', '365', 'm365', 'onedrive', 'microsoft'],
    'baidu_pan': ['百度', '度盘', '网盘', 'bd', 'baidu'],
    'quark_pan': ['夸克', 'kk', '网盘', 'quark'],
    'aliyun_pan': ['阿里', '网盘', 'alipan', 'aliyun'],
    'jianguoyun': ['坚果云', 'jgy', 'webdav'],
    'dropbox': ['dropbox', 'dbx'],
    'netflix': ['netflix', 'nf', '奈飞', '网飞'],
    'youtube': ['youtube', 'yt', '油管', 'ytb'],
    'disney': ['disney', '迪士尼', 'd+'],
    'apple_one': ['apple one', '苹果全家桶'],
    'bilibili': ['b站', 'bili', 'blbl', '小破站', '哔哩哔哩', '大会员'],
    'iqiyi': ['爱奇艺', 'aqy', '奇异果', 'iqiyi'],
    'tencent_video': ['腾讯', 'tx', 'qq视频', 'vqq', '腾讯视频'],
    'youku': ['优酷', 'yk', '酷喵', 'youku'],
    'mango_tv': ['芒果', 'mgtv', 'mg'],
    'spotify': ['spotify', '声田'],
    'apple_music': ['apple music', 'am', '苹果音乐'],
    'netease_music': ['网易云', 'wyy', '云音乐', '163', '黑胶'],
    'qq_music': ['qq音乐', '绿钻', 'qqm', 'qq music'],
    'kugou_music': ['酷狗', 'kg', 'kugou'],
    'qishui_music': ['汽水', 'qs', '抖音音乐'],
    'weread': ['微信读书', 'wxds', '读书', 'weread'],
    'qq_read': ['qq阅读', '阅读'],
    'qidian_read': ['起点', 'qd', '小说', 'qidian'],
    'ximalaya': ['喜马拉雅', 'xmly', '听书'],
    '88vip': ['淘宝', 'tb', 'taobao', '天猫', '88vip'],
    'jd_plus': ['京东', 'jd', 'plus'],
    'hema_diamond': ['盒马', 'hm', 'hema', '钻石卡'],
    'pdd_month_card': ['拼多多', 'pdd', '月卡'],
    'amazon_prime': ['amazon', 'prime', '亚马逊'],
    'meituan': ['美团', 'mt', '外卖', '神会员'],
    'eleme': ['饿了么', 'elm', '外卖', '吃货卡'],
    'sams_club': ['山姆', 'sm', 'sams'],
    'costco': ['开市客', 'costco'],
    'ps_plus': ['ps', 'psn', 'playstation', '索尼'],
    'xbox_gp': ['xbox', 'xgp', 'game pass'],
    'nintendo': ['ns', 'switch', '任天堂', 'nso'],
    'uu_booster': ['uu', '加速器', '网易uu'],
    'dnf_mobile_black_diamond': ['地下城', 'dnf', '黑钻', '勇士'],
    'genshin_welkin': ['原神', 'ys', '月卡', '空月', 'mihoyo'],
    'hsr_express_pass': ['星铁', '崩铁', '崩坏', 'hsr', 'mihoyo'],
    'zzz_inter_knot': ['绝区零', 'zql', 'zzz', 'mihoyo'],
    'tencent_cvm': ['腾讯云', 'cvm', '服务器', 'txy'],
    'tencent_domain': ['腾讯云', 'dnspod', '域名'],
    'aliyun_ecs': ['阿里云', 'ecs', '服务器', 'aly'],
    'cloudflare_domain': ['cloudflare', 'cf', '域名'],
    'mobile_plan': ['话费', '手机套餐', '月租'],
    'broadband': ['宽带', '光纤', '家庭宽带'],
    'china_telecom_monthly': ['电信', 'dx', '189', '话费', '月租'],
    'china_telecom_family': ['电信', 'dx', '189', '宽带', '家庭套餐'],
    'china_mobile_monthly': ['移动', 'yd', '10086', '话费', '月租'],
    'china_mobile_family': ['移动', 'yd', '10086', '宽带', '家庭套餐'],
    'china_unicom_monthly': ['联通', 'lt', '10010', '话费', '月租'],
    'china_unicom_family': ['联通', 'lt', '10010', '宽带', '家庭套餐'],
    'kfc_dashen': ['肯德基', 'kfc', '大神卡'],
    'mcdonalds_ohcard': ['麦当劳', 'mdl', '金拱门', '麦金卡', 'm记'],
    'burger_king_card': ['汉堡王', 'hbw', 'bk', '国王卡'],
    'pizzahut_card': ['必胜客', 'bsk', '尊享卡'],
    'luckin_coffee': ['瑞幸', 'rx', '咖啡', 'luckin', '生椰'],
    'leo_fitness': ['乐刻', 'lk', '健身'],
    'keep': ['keep', '健身'],
    'xunji': ['训记', 'xj', '健身'],
    'zhihu': ['知乎', 'zh', '盐选'],
    'hupu_vip': ['虎扑', 'hp', 'hupu'],
    'tieba_vip': ['贴吧', 'tb', '百度贴吧'],
    'weibo_vip': ['微博', 'wb', 'weibo'],
  };

  static String _compact(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[\s_\-:：/()（）.·+]+'), '');

  /// Subsequence tightness score in `0..60`, or `0` if [needle] is not an
  /// ordered subsequence of [haystack].
  static int _subsequenceScore(String needle, String haystack) {
    if (needle.length < 2 || haystack.isEmpty || needle.length > haystack.length) {
      return 0;
    }
    var ni = 0;
    var firstMatch = -1;
    var lastMatch = -1;
    for (var hi = 0; hi < haystack.length && ni < needle.length; hi++) {
      if (haystack.codeUnitAt(hi) == needle.codeUnitAt(ni)) {
        if (firstMatch < 0) firstMatch = hi;
        lastMatch = hi;
        ni++;
      }
    }
    if (ni < needle.length) return 0;
    final span = (lastMatch - firstMatch + 1).clamp(needle.length, 999);
    final compactness = (needle.length / span).clamp(0.0, 1.0);
    return 42 + (compactness * 18).round();
  }

  /// Ranks [presets] against [query] across service name, key, domain, and
  /// Chinese/English/Pinyin shorthand aliases, supporting multi-token &
  /// subsequence fuzzy matching.
  static List<ServicePreset> fuzzySearch(
    List<ServicePreset> presets,
    String query, {
    int limit = 8,
  }) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) {
      return limit > 0 ? presets.take(limit).toList() : presets;
    }
    final qCompact = _compact(trimmed);
    final tokens = trimmed
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();

    final scored = <({ServicePreset preset, int score, int index})>[];
    for (var i = 0; i < presets.length; i++) {
      final p = presets[i];
      final nameLower = p.name.toLowerCase();
      final keyLower = p.key.toLowerCase();
      final urlLower = p.url.toLowerCase();
      final aliases = presetAliases[p.key] ?? const <String>[];

      final nameCompact = _compact(nameLower);
      final keyCompact = _compact(keyLower);
      final urlCompact = _compact(urlLower);
      final aliasCompacts = aliases.map(_compact).toList();

      var bestScore = 0;

      // 1. Exact / prefix match
      if (nameLower == trimmed ||
          keyLower == trimmed ||
          (qCompact.isNotEmpty &&
              (nameCompact == qCompact ||
                  keyCompact == qCompact ||
                  aliasCompacts.any((a) => a == qCompact)))) {
        bestScore = 100;
      } else if (nameLower.startsWith(trimmed) ||
          keyLower.startsWith(trimmed) ||
          (qCompact.isNotEmpty &&
              (nameCompact.startsWith(qCompact) ||
                  keyCompact.startsWith(qCompact) ||
                  aliasCompacts.any((a) => a.startsWith(qCompact))))) {
        bestScore = 92;
      }
      // 2. Direct substring match
      else if (nameLower.contains(trimmed) ||
          keyLower.contains(trimmed) ||
          urlLower.contains(trimmed) ||
          aliases.any((a) => a.toLowerCase().contains(trimmed)) ||
          (qCompact.isNotEmpty &&
              (nameCompact.contains(qCompact) ||
                  keyCompact.contains(qCompact) ||
                  urlCompact.contains(qCompact) ||
                  aliasCompacts.any((a) => a.contains(qCompact))))) {
        bestScore = 80;
      }
      // 3. Multi-token AND match
      else if (tokens.length > 1) {
        final combined =
            '$nameLower $keyLower $urlLower ${aliases.join(' ').toLowerCase()}';
        if (tokens.every(combined.contains)) {
          bestScore = 72;
        }
      }

      // 4. Ordered character subsequence match (e.g. "cgpt" -> "ChatGPT Plus", "qq绿" -> "QQ 音乐绿钻")
      if (bestScore == 0 && qCompact.length >= 2) {
        final candidates = [nameCompact, keyCompact, ...aliasCompacts];
        for (final c in candidates) {
          final subScore = _subsequenceScore(qCompact, c);
          if (subScore > bestScore) {
            bestScore = subScore;
          }
        }
      }

      if (bestScore > 0) {
        scored.add((preset: p, score: bestScore, index: i));
      }
    }

    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.index.compareTo(b.index);
    });

    if (limit > 0 && scored.length > limit) {
      return scored.take(limit).map((e) => e.preset).toList();
    }
    return scored.map((e) => e.preset).toList();
  }
}
