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
    ServicePreset(key: 'wps', name: 'WPS 超级会员', icon: 'doc', color: '#EB3323', price: 148.0, currency: 'CNY', unit: 'year', count: 1, category: 'tools', url: 'https://vip.wps.cn'),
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
    ServicePreset(key: 'baidu_pan', name: '百度网盘 SVIP', icon: 'cloud', color: '#2979FF', price: 25.0, currency: 'CNY', unit: 'month', count: 1, category: 'cloud', url: 'https://pan.baidu.com'),
    ServicePreset(key: 'quark_pan', name: '夸克网盘 SVIP', icon: 'cloud', color: '#4F46E5', price: 20.0, currency: 'CNY', unit: 'month', count: 1, category: 'cloud', url: 'https://pan.quark.cn'),
    ServicePreset(key: 'aliyun_pan', name: '阿里云盘会员', icon: 'cloud', color: '#6366F1', price: 18.0, currency: 'CNY', unit: 'month', count: 1, category: 'cloud', url: 'https://www.alipan.com'),
    ServicePreset(key: 'jianguoyun', name: '坚果云专业版', icon: 'cloud', color: '#3B82F6', price: 199.0, currency: 'CNY', unit: 'year', count: 1, category: 'cloud', url: 'https://www.jianguoyun.com'),
    ServicePreset(key: 'dropbox', name: 'Dropbox Plus', icon: 'cloud', color: '#0061FF', price: 11.99, currency: 'USD', unit: 'month', count: 1, category: 'cloud', url: 'https://www.dropbox.com'),
    ServicePreset(key: 'netflix', name: 'Netflix 高级', icon: 'film', color: '#E50914', price: 93.0, currency: 'HKD', unit: 'month', count: 1, category: 'entertainment', url: 'https://www.netflix.com'),
    ServicePreset(key: 'youtube', name: 'YouTube Premium', icon: 'play', color: '#FF0000', price: 13.99, currency: 'USD', unit: 'month', count: 1, category: 'entertainment', url: 'https://www.youtube.com'),
    ServicePreset(key: 'disney', name: 'Disney+', icon: 'film', color: '#113CCF', price: 73.0, currency: 'HKD', unit: 'month', count: 1, category: 'entertainment', url: 'https://www.disneyplus.com'),
    ServicePreset(key: 'apple_one', name: 'Apple One', icon: 'apps', color: '#1D1D1F', price: 19.95, currency: 'USD', unit: 'month', count: 1, category: 'entertainment', url: 'https://www.apple.com'),
    ServicePreset(key: 'bilibili', name: '哔哩哔哩大会员', icon: 'tv', color: '#FB7299', price: 25.0, currency: 'CNY', unit: 'month', count: 1, category: 'entertainment', url: 'https://www.bilibili.com'),
    ServicePreset(key: 'iqiyi', name: '爱奇艺黄金VIP', icon: 'tv', color: '#00BE06', price: 25.0, currency: 'CNY', unit: 'month', count: 1, category: 'entertainment', url: 'https://www.iqiyi.com'),
    ServicePreset(key: 'tencent_video', name: '腾讯视频 VIP', icon: 'tv', color: '#FF6A00', price: 25.0, currency: 'CNY', unit: 'month', count: 1, category: 'entertainment', url: 'https://v.qq.com'),
    ServicePreset(key: 'youku', name: '优酷 VIP', icon: 'tv', color: '#00A0E9', price: 25.0, currency: 'CNY', unit: 'month', count: 1, category: 'entertainment', url: 'https://www.youku.com'),
    ServicePreset(key: 'mango_tv', name: '芒果 TV 会员', icon: 'tv', color: '#FF7013', price: 22.0, currency: 'CNY', unit: 'month', count: 1, category: 'entertainment', url: 'https://www.mgtv.com'),
    ServicePreset(key: 'spotify', name: 'Spotify Premium', icon: 'music', color: '#1DB954', price: 68.0, currency: 'HKD', unit: 'month', count: 1, category: 'music-reading', url: 'https://www.spotify.com'),
    ServicePreset(key: 'apple_music', name: 'Apple Music', icon: 'music', color: '#FA243C', price: 11.0, currency: 'CNY', unit: 'month', count: 1, category: 'music-reading', url: 'https://music.apple.com'),
    ServicePreset(key: 'netease_music', name: '网易云音乐黑胶 VIP', icon: 'music', color: '#D43C33', price: 15.0, currency: 'CNY', unit: 'month', count: 1, category: 'music-reading', url: 'https://music.163.com'),
    ServicePreset(key: 'qq_music', name: 'QQ 音乐绿钻', icon: 'music', color: '#31C27C', price: 15.0, currency: 'CNY', unit: 'month', count: 1, category: 'music-reading', url: 'https://y.qq.com'),
    ServicePreset(key: 'weread', name: '微信读书付费会员', icon: 'book', color: '#07C160', price: 19.0, currency: 'CNY', unit: 'month', count: 1, category: 'music-reading', url: 'https://weread.qq.com'),
    ServicePreset(key: 'zhihu', name: '知乎盐选会员', icon: 'book', color: '#0066FF', price: 19.0, currency: 'CNY', unit: 'month', count: 1, category: 'music-reading', url: 'https://www.zhihu.com'),
    ServicePreset(key: 'ximalaya', name: '喜马拉雅 VIP', icon: 'music', color: '#F86442', price: 25.0, currency: 'CNY', unit: 'month', count: 1, category: 'music-reading', url: 'https://www.ximalaya.com'),
    ServicePreset(key: '88vip', name: '淘宝 88VIP', icon: 'bag', color: '#FF5000', price: 88.0, currency: 'CNY', unit: 'year', count: 1, category: 'shopping', url: 'https://www.taobao.com'),
    ServicePreset(key: 'jd_plus', name: '京东 PLUS 会员', icon: 'bag', color: '#E1251B', price: 99.0, currency: 'CNY', unit: 'year', count: 1, category: 'shopping', url: 'https://www.jd.com'),
    ServicePreset(key: 'amazon_prime', name: 'Amazon Prime', icon: 'bag', color: '#00A8E1', price: 14.99, currency: 'USD', unit: 'month', count: 1, category: 'shopping', url: 'https://www.amazon.com'),
    ServicePreset(key: 'meituan', name: '美团神会员', icon: 'bag', color: '#FFC300', price: 15.0, currency: 'CNY', unit: 'month', count: 1, category: 'shopping', url: 'https://www.meituan.com'),
    ServicePreset(key: 'eleme', name: '饿了么超级吃货卡', icon: 'bag', color: '#0091FF', price: 15.0, currency: 'CNY', unit: 'month', count: 1, category: 'shopping', url: 'https://www.ele.me'),
    ServicePreset(key: 'sams_club', name: '山姆会员商店', icon: 'bag', color: '#0067A0', price: 260.0, currency: 'CNY', unit: 'year', count: 1, category: 'shopping', url: 'https://www.samsclub.cn'),
    ServicePreset(key: 'costco', name: 'Costco 开市客会员', icon: 'bag', color: '#E31837', price: 299.0, currency: 'CNY', unit: 'year', count: 1, category: 'shopping', url: 'https://www.costco.com.cn'),
    ServicePreset(key: 'keep', name: 'Keep 会员', icon: 'fitness', color: '#23B891', price: 19.0, currency: 'CNY', unit: 'month', count: 1, category: 'shopping', url: 'https://www.gotokeep.com'),
    ServicePreset(key: 'ps_plus', name: 'PlayStation Plus', icon: 'game', color: '#003087', price: 425.0, currency: 'HKD', unit: 'year', count: 1, category: 'gaming', url: 'https://www.playstation.com'),
    ServicePreset(key: 'xbox_gp', name: 'Xbox Game Pass', icon: 'game', color: '#107C10', price: 79.0, currency: 'HKD', unit: 'month', count: 1, category: 'gaming', url: 'https://www.xbox.com'),
    ServicePreset(key: 'nintendo', name: 'Nintendo Switch Online', icon: 'game', color: '#E60012', price: 155.0, currency: 'HKD', unit: 'year', count: 1, category: 'gaming', url: 'https://www.nintendo.com'),
    ServicePreset(key: 'uu_booster', name: '网易 UU 加速器', icon: 'bolt', color: '#22C55E', price: 30.0, currency: 'CNY', unit: 'month', count: 1, category: 'gaming', url: 'https://uu.163.com'),
    ServicePreset(key: 'tencent_cvm', name: '腾讯云服务器 CVM', icon: 'server', color: '#0052D9', price: 68.0, currency: 'CNY', unit: 'month', count: 1, category: 'network', url: 'https://cloud.tencent.com'),
    ServicePreset(key: 'tencent_domain', name: '腾讯云域名 / DNSPod', icon: 'globe', color: '#0052D9', price: 55.0, currency: 'CNY', unit: 'year', count: 1, category: 'network', url: 'https://www.dnspod.cn'),
    ServicePreset(key: 'aliyun_ecs', name: '阿里云轻量服务器', icon: 'server', color: '#FF6A00', price: 68.0, currency: 'CNY', unit: 'year', count: 1, category: 'network', url: 'https://www.aliyun.com'),
    ServicePreset(key: 'cloudflare_domain', name: 'Cloudflare 域名续费', icon: 'globe', color: '#F38020', price: 10.44, currency: 'USD', unit: 'year', count: 1, category: 'network', url: 'https://dash.cloudflare.com'),
    ServicePreset(key: 'mobile_plan', name: '手机话费套餐', icon: 'phone', color: '#0EA5E9', price: 59.0, currency: 'CNY', unit: 'month', count: 1, category: 'telecom', url: ''),
    ServicePreset(key: 'broadband', name: '家庭宽带', icon: 'wifi', color: '#0284C7', price: 100.0, currency: 'CNY', unit: 'month', count: 1, category: 'telecom', url: ''),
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
}
