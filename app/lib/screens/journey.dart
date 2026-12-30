import 'package:flutter/material.dart';

import '../content.dart';
import '../state.dart';
import '../theme.dart';
import 'china.dart';
import 'learn.dart';

/// The lessons are a journey across China. Every level visits new places, seen
/// from above; HSK 5 ends on the moon and HSK 6 visits the best of the culture;
/// HSK 7–9 goes through poems, old stories and the China of today.
/// The names are ids of China stories.
const _route = <int, List<String>>{
  1: ['beijing', 'changcheng', 'tianjin'],
  2: ['luoyang', 'xian', 'dunhuang'],
  3: ['chengdu', 'chongqing', 'guilin', 'kunming'],
  4: ['guangzhou', 'shenzhen', 'xiamen', 'hangzhou', 'yiwu', 'suzhou'],
  5: ['shanghai', 'nanjing', 'wuhan', 'qingdao', 'harbin', 'gaotie', 'tiangong', 'changetanyue'],
  6: ['cha', 'ciqi', 'duanwu', 'jingju', 'yuanxiao', 'taiji', 'sichou', 'zhongqiu', 'beidou'],
  7: [
    'chunjie', 'kuaizi', 'xiongyouchengzhu', 'shufa', 'libai', 'gaoshanliushui', 'yuanlongping', 'zhenghe', 'han', 'tang', 'song',
    'shengxiao', 'niulangzhinv', 'kuafuzhuiri', 'yugongyishan', 'jingweitianhai', 'chengfengpolang', 'pengchengwanli', 'jintian',
  ],
};

/// Colours of the stops: jade, river blue, violet, seal red, gold, porcelain teal.
const _levelColors = [Color(0xFF12805C), Color(0xFF1F63C8), Color(0xFF7440B8), Color(0xFFC2261A), Color(0xFFD08A00),
  Color(0xFF0F7F93), Color(0xFFB0305F)];
Color levelColor(int level) => _levelColors[(level - 1).clamp(0, _levelColors.length - 1)];

const _icons = <String, IconData>{
  'greet': Icons.waving_hand_rounded, 'me': Icons.person_rounded, 'family': Icons.family_restroom_rounded,
  'people': Icons.groups_rounded, 'num': Icons.pin_rounded, 'count': Icons.calculate_rounded,
  'time': Icons.schedule_rounded, 'date': Icons.calendar_month_rounded, 'ask': Icons.help_rounded,
  'this': Icons.touch_app_rounded, 'eat': Icons.ramen_dining_rounded, 'drink': Icons.emoji_food_beverage_rounded,
  'shop': Icons.shopping_basket_rounded, 'place': Icons.place_rounded, 'school': Icons.school_rounded,
  'school2': Icons.auto_stories_rounded, 'move': Icons.directions_walk_rounded, 'daily': Icons.wb_sunny_rounded,
  'talk': Icons.chat_rounded, 'fun': Icons.sports_esports_rounded, 'weather': Icons.cloud_rounded,
  'small': Icons.extension_rounded,
  'family2': Icons.elderly_rounded, 'body': Icons.accessibility_new_rounded, 'color': Icons.palette_rounded,
  'cafe': Icons.local_cafe_rounded, 'city': Icons.location_city_rounded, 'where': Icons.explore_rounded,
  'travel': Icons.luggage_rounded, 'dir': Icons.swap_vert_rounded, 'class': Icons.co_present_rounded,
  'sport': Icons.sports_soccer_rounded, 'party': Icons.cake_rounded, 'world': Icons.public_rounded,
  'when': Icons.update_rounded, 'link': Icons.link_rounded, 'gram': Icons.build_rounded,
  'home3': Icons.cottage_rounded, 'table3': Icons.rice_bowl_rounded, 'fresh3': Icons.agriculture_rounded,
  'wear3': Icons.checkroom_rounded, 'season3': Icons.local_florist_rounded, 'compass3': Icons.near_me_rounded,
  'town3': Icons.apartment_rounded, 'ride3': Icons.directions_bus_rounded, 'body3': Icons.face_rounded,
  'health3': Icons.favorite_rounded, 'feel3': Icons.mood_rounded, 'folk3': Icons.diversity_3_rounded,
  'life3': Icons.celebration_rounded, 'fest3': Icons.festival_rounded, 'when3': Icons.history_rounded,
  'long3': Icons.hourglass_bottom_rounded, 'study3': Icons.edit_note_rounded, 'campus3': Icons.menu_book_rounded,
  'lang3': Icons.translate_rounded, 'work3': Icons.work_rounded, 'net3': Icons.smartphone_rounded,
  'pay3': Icons.payments_rounded, 'leisure3': Icons.piano_rounded, 'world3': Icons.pets_rounded,
  'think3': Icons.psychology_rounded, 'adj3': Icons.tune_rounded, 'how3': Icons.balance_rounded,
  'if3': Icons.alt_route_rounded, 'prep3': Icons.handyman_rounded,
  'family4': Icons.house_rounded, 'persons4': Icons.badge_rounded, 'character4': Icons.emoji_people_rounded,
  'feel4': Icons.volunteer_activism_rounded, 'feel4b': Icons.sentiment_satisfied_alt_rounded, 'body4': Icons.clean_hands_rounded,
  'ill4': Icons.medical_services_rounded, 'food4': Icons.bakery_dining_rounded, 'taste4': Icons.restaurant_rounded,
  'home4': Icons.chair_rounded, 'clothes4': Icons.dry_cleaning_rounded, 'shop4': Icons.shopping_bag_rounded,
  'money4': Icons.savings_rounded, 'city4': Icons.signpost_rounded, 'transport4': Icons.traffic_rounded,
  'trip4': Icons.flight_rounded, 'nature4': Icons.park_rounded, 'weather4': Icons.thunderstorm_rounded,
  'study4': Icons.history_edu_rounded, 'exam4': Icons.quiz_rounded, 'read4': Icons.import_contacts_rounded,
  'office4': Icons.factory_rounded, 'skill4': Icons.workspace_premium_rounded, 'effort4': Icons.trending_up_rounded,
  'talk4': Icons.forum_rounded, 'party4': Icons.nightlife_rounded, 'net4': Icons.wifi_rounded,
  'net42': Icons.travel_explore_rounded, 'show4': Icons.theater_comedy_rounded, 'sport4': Icons.emoji_events_rounded,
  'law4': Icons.gavel_rounded, 'time4': Icons.alarm_rounded, 'time42': Icons.watch_rounded,
  'day4': Icons.event_rounded, 'quant4': Icons.stacked_bar_chart_rounded, 'quant42': Icons.functions_rounded,
  'mw4': Icons.straighten_rounded, 'pos4': Icons.my_location_rounded, 'pos42': Icons.open_with_rounded,
  'hand4': Icons.back_hand_rounded, 'hand42': Icons.directions_run_rounded, 'proc4': Icons.settings_rounded,
  'proc42': Icons.autorenew_rounded, 'situation4': Icons.lightbulb_rounded, 'situation42': Icons.fact_check_rounded,
  'degree4': Icons.speed_rounded, 'degree42': Icons.compare_arrows_rounded, 'adj4': Icons.star_rounded,
  'adj42': Icons.fitness_center_rounded, 'logic4': Icons.account_tree_rounded, 'logic42': Icons.hub_rounded,
  // HSK 5
  'nature5': Icons.landscape_rounded, 'animal5': Icons.pest_control_rounded, 'plant5': Icons.grass_rounded,
  'weather5': Icons.ac_unit_rounded, 'body5': Icons.monitor_heart_rounded, 'health5': Icons.vaccines_rounded,
  'ill5': Icons.healing_rounded, 'food5': Icons.set_meal_rounded, 'cook5': Icons.soup_kitchen_rounded,
  'home5': Icons.weekend_rounded, 'house5': Icons.vpn_key_rounded, 'thing5': Icons.category_rounded,
  'wear5': Icons.diamond_rounded, 'family5': Icons.escalator_warning_rounded, 'love5': Icons.favorite_border_rounded,
  'people5': Icons.face_retouching_natural_rounded, 'job5': Icons.engineering_rounded, 'char5': Icons.self_improvement_rounded,
  'feel5': Icons.sentiment_very_satisfied_rounded, 'feel52': Icons.sentiment_dissatisfied_rounded, 'mind5': Icons.psychology_alt_rounded,
  'think5': Icons.tips_and_updates_rounded, 'talk5': Icons.campaign_rounded, 'say5': Icons.record_voice_over_rounded,
  'study5': Icons.local_library_rounded, 'exam5': Icons.assignment_turned_in_rounded, 'uni5': Icons.account_balance_rounded,
  'write5': Icons.draw_rounded, 'work5': Icons.business_center_rounded, 'office5': Icons.print_rounded,
  'firm5': Icons.storefront_rounded, 'money5': Icons.account_balance_wallet_rounded, 'trade5': Icons.handshake_rounded,
  'shop5': Icons.local_offer_rounded, 'goods5': Icons.inventory_2_rounded, 'net5': Icons.laptop_mac_rounded,
  'tech5': Icons.memory_rounded, 'science5': Icons.biotech_rounded, 'space5': Icons.rocket_launch_rounded,
  'media5': Icons.newspaper_rounded, 'film5': Icons.movie_rounded, 'art5': Icons.brush_rounded,
  'music5': Icons.music_note_rounded, 'sport5': Icons.sports_martial_arts_rounded, 'game5': Icons.military_tech_rounded,
  'city5': Icons.domain_rounded, 'road5': Icons.train_rounded, 'drive5': Icons.directions_car_rounded,
  'trip5': Icons.beach_access_rounded, 'state5': Icons.flag_rounded, 'law5': Icons.policy_rounded,
  'society5': Icons.groups_2_rounded, 'history5': Icons.castle_rounded, 'feast5': Icons.card_giftcard_rounded,
  'time5': Icons.timelapse_rounded, 'time52': Icons.more_time_rounded, 'amount5': Icons.bar_chart_rounded,
  'measure5': Icons.square_foot_rounded, 'place5': Icons.zoom_out_map_rounded, 'shape5': Icons.interests_rounded,
  'hand5': Icons.pan_tool_rounded, 'move5': Icons.roller_skating_rounded, 'change5': Icons.change_circle_rounded,
  'plan5': Icons.checklist_rounded, 'solve5': Icons.construction_rounded, 'power5': Icons.bolt_rounded,
  'danger5': Icons.warning_rounded, 'help5': Icons.support_rounded, 'good5': Icons.thumb_up_rounded,
  'bad5': Icons.thumb_down_rounded, 'how5': Icons.query_stats_rounded, 'manner5': Icons.format_paint_rounded,
  'link5': Icons.polyline_rounded, 'link52': Icons.schema_rounded, 'little5': Icons.widgets_rounded,
  // HSK 6 and the topics added with it
  'land6': Icons.terrain_rounded, 'water6': Icons.water_rounded, 'sky6': Icons.thunderstorm_rounded,
  'disaster6': Icons.volcano_rounded, 'animal6': Icons.pets_rounded, 'plant6': Icons.local_florist_rounded,
  'farm6': Icons.agriculture_rounded, 'body6': Icons.accessibility_rounded, 'inner6': Icons.favorite_rounded,
  'sick6': Icons.sick_rounded, 'cure6': Icons.medication_rounded, 'fit6': Icons.fitness_center_rounded,
  'food6': Icons.bakery_dining_rounded, 'kitchen6': Icons.kitchen_rounded, 'home6': Icons.chair_rounded,
  'house6': Icons.apartment_rounded, 'tool6': Icons.hardware_rounded, 'stuff6': Icons.backpack_rounded,
  'wear6': Icons.checkroom_rounded, 'family6': Icons.family_restroom_rounded,
  'marry6': Icons.volunteer_activism_rounded, 'people6': Icons.diversity_3_rounded, 'char6': Icons.psychology_rounded,
  'char62': Icons.emoji_people_rounded, 'happy6': Icons.celebration_rounded, 'sad6': Icons.water_drop_rounded,
  'mind6': Icons.lightbulb_rounded, 'view6': Icons.visibility_rounded, 'talk6': Icons.question_answer_rounded,
  'say6': Icons.mic_rounded, 'argue6': Icons.balance_rounded, 'study6': Icons.menu_book_rounded,
  'uni6': Icons.school_rounded, 'lang6': Icons.translate_rounded, 'write6': Icons.edit_note_rounded,
  'book6': Icons.library_books_rounded, 'media6': Icons.podcasts_rounded, 'film6': Icons.theaters_rounded,
  'music6': Icons.piano_rounded, 'sport6': Icons.sports_basketball_rounded, 'play6': Icons.toys_rounded,
  'job6': Icons.badge_rounded, 'career6': Icons.trending_up_rounded, 'office6': Icons.meeting_room_rounded,
  'firm6': Icons.factory_rounded, 'money6': Icons.savings_rounded, 'finance6': Icons.currency_exchange_rounded,
  'shop6': Icons.shopping_cart_rounded, 'trade6': Icons.receipt_long_rounded, 'cargo6': Icons.local_shipping_rounded,
  'net6': Icons.phone_iphone_rounded, 'tech6': Icons.smart_toy_rounded, 'science6': Icons.science_rounded,
  'space6': Icons.satellite_alt_rounded, 'world6': Icons.language_rounded, 'travel6': Icons.flight_takeoff_rounded,
  'city6': Icons.location_city_rounded, 'drive6': Icons.traffic_rounded, 'state6': Icons.account_balance_rounded,
  'law6': Icons.verified_user_rounded, 'army6': Icons.shield_rounded, 'history6': Icons.hourglass_bottom_rounded,
  'feast6': Icons.festival_rounded, 'life6': Icons.spa_rounded, 'success6': Icons.workspace_premium_rounded,
  'when6': Icons.history_toggle_off_rounded, 'date6': Icons.today_rounded, 'long6': Icons.all_inclusive_rounded,
  'often6': Icons.repeat_rounded, 'amount6': Icons.pie_chart_rounded, 'size6': Icons.height_rounded,
  'place6': Icons.near_me_rounded, 'hand6': Icons.front_hand_rounded, 'act6': Icons.directions_run_rounded,
  'hide6': Icons.visibility_off_rounded, 'cause6': Icons.device_hub_rounded, 'change6': Icons.transform_rounded,
  'differ6': Icons.difference_rounded, 'good6': Icons.auto_awesome_rounded, 'bad6': Icons.heart_broken_rounded,
  'plan6': Icons.map_rounded, 'give6': Icons.redeem_rounded, 'adv6': Icons.tune_rounded,
  'adv62': Icons.equalizer_rounded, 'link6': Icons.linear_scale_rounded,
  'online4': Icons.public_rounded, 'train4': Icons.directions_subway_rounded, 'online5': Icons.devices_rounded,
  'sweet5': Icons.icecream_rounded, 'polite5': Icons.sentiment_satisfied_rounded,
};

/// HSK 7–9 has 264 topics. Their ids are a letter for the theme and a number: a1_7, a2_7.
const _themes = <String, List<IconData>>{
  '0': [Icons.auto_stories_rounded, Icons.history_edu_rounded, Icons.format_quote_rounded],
  '1': [Icons.explore_rounded, Icons.place_rounded, Icons.zoom_out_map_rounded],
  '2': [Icons.back_hand_rounded, Icons.pan_tool_alt_rounded, Icons.sports_gymnastics_rounded],
  '3': [Icons.autorenew_rounded, Icons.show_chart_rounded, Icons.change_circle_rounded],
  '4': [Icons.hub_rounded, Icons.link_rounded, Icons.account_tree_rounded],
  '5': [Icons.auto_awesome_rounded, Icons.diamond_rounded, Icons.thumb_up_rounded],
  '6': [Icons.report_rounded, Icons.thumb_down_rounded, Icons.broken_image_rounded],
  '7': [Icons.flag_rounded, Icons.bolt_rounded, Icons.checklist_rounded],
  '8': [Icons.handshake_rounded, Icons.diversity_1_rounded, Icons.waving_hand_rounded],
  '9': [Icons.extension_rounded, Icons.tune_rounded, Icons.linear_scale_rounded],
  'a': [Icons.landscape_rounded, Icons.water_rounded, Icons.wb_twilight_rounded],
  'b': [Icons.local_florist_rounded, Icons.pets_rounded, Icons.park_rounded],
  'c': [Icons.favorite_rounded, Icons.healing_rounded, Icons.accessibility_new_rounded],
  'd': [Icons.ramen_dining_rounded, Icons.soup_kitchen_rounded, Icons.bakery_dining_rounded],
  'e': [Icons.chair_rounded, Icons.handyman_rounded, Icons.light_rounded],
  'f': [Icons.checkroom_rounded, Icons.face_rounded, Icons.diamond_rounded],
  'g': [Icons.family_restroom_rounded, Icons.home_rounded, Icons.child_care_rounded],
  'h': [Icons.psychology_rounded, Icons.emoji_people_rounded, Icons.sentiment_satisfied_rounded],
  'i': [Icons.mood_rounded, Icons.volunteer_activism_rounded, Icons.water_drop_rounded],
  'j': [Icons.lightbulb_rounded, Icons.travel_explore_rounded, Icons.balance_rounded],
  'k': [Icons.forum_rounded, Icons.record_voice_over_rounded, Icons.translate_rounded],
  'l': [Icons.school_rounded, Icons.menu_book_rounded, Icons.edit_note_rounded],
  'm': [Icons.palette_rounded, Icons.theaters_rounded, Icons.piano_rounded],
  'n': [Icons.podcasts_rounded, Icons.newspaper_rounded, Icons.devices_rounded],
  'o': [Icons.sports_soccer_rounded, Icons.emoji_events_rounded, Icons.hiking_rounded],
  'p': [Icons.badge_rounded, Icons.groups_rounded, Icons.work_rounded],
  'q': [Icons.savings_rounded, Icons.storefront_rounded, Icons.trending_up_rounded],
  'r': [Icons.precision_manufacturing_rounded, Icons.build_rounded, Icons.factory_rounded],
  's': [Icons.science_rounded, Icons.rocket_launch_rounded, Icons.biotech_rounded],
  't': [Icons.commute_rounded, Icons.local_shipping_rounded, Icons.sailing_rounded],
  'u': [Icons.location_city_rounded, Icons.apartment_rounded, Icons.construction_rounded],
  'v': [Icons.account_balance_rounded, Icons.how_to_vote_rounded, Icons.public_rounded],
  'w': [Icons.gavel_rounded, Icons.shield_rounded, Icons.verified_user_rounded],
  'x': [Icons.temple_buddhist_rounded, Icons.festival_rounded, Icons.hourglass_bottom_rounded],
  'y': [Icons.schedule_rounded, Icons.calendar_month_rounded, Icons.hourglass_top_rounded],
  'z': [Icons.bar_chart_rounded, Icons.straighten_rounded, Icons.calculate_rounded],
};

IconData unitIcon(Unit u) {
  final icon = _icons[u.id];
  if (icon != null) return icon;
  final theme = _themes[u.id[0]];
  if (u.level < 7 || theme == null) return Icons.star_rounded;
  return theme[(int.parse(u.id.substring(1, u.id.length - 2)) - 1) % theme.length];
}

const _stop = 132.0, _sign = 138.0;
const _bend = [0.0, .22, 0.0, -.22];
double _x(int place, double width) => width * (.5 + _bend[place % 4]);

/// The parts of one level. Each part is one place with its own picture.
List<Widget> journey(BuildContext context, int level, List<Unit> units, Unit? next) {
  final places = _route[level] ?? _route.values.last;
  final parts = <Widget>[];
  var from = 0;
  var enter = .5;
  for (var i = 0; i < places.length; i++) {
    final to = (units.length * (i + 1) / places.length).round();
    if (to <= from) continue;
    parts.add(_Region(
        place: places[i], number: i + 1, level: level, units: units.sublist(from, to), next: next,
        first: i == 0, last: i == places.length - 1, enter: enter));
    enter = (.5 + _x(to - from - 1, 1)) / 2;
    from = to;
  }
  return parts;
}

class _Region extends StatelessWidget {
  const _Region({required this.place, required this.number, required this.level, required this.units,
      required this.next, required this.first, required this.last, required this.enter});
  final String place;
  final double enter; // where the road comes in from the place before
  final int number, level;
  final List<Unit> units;
  final Unit? next;
  final bool first, last;

  @override
  Widget build(BuildContext context) {
    Article? story;
    for (final a in app.content.articles) {
      if (a.id == place) story = a;
    }
    final done = units.every((u) => app.doneIn(u) == u.lessons);
    final here = units.any((u) => u == next);
    return Stack(children: [
      Positioned.fill(
        child: Image.asset('assets/photos/map_$place.webp',
            fit: BoxFit.cover,
            cacheWidth: 720,
            excludeFromSemantics: true,
            errorBuilder: (_, __, ___) => story == null ? ColoredBox(color: levelColor(level)) : StoryArt(story)),
      ),
      // Soft edges, so one landscape flows into the next.
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, .1, .9, 1],
                colors: [
                  first ? ground : const Color(0xFF0B1130),
                  Color(app.dark ? 0x8C0B1130 : 0x330B1130),
                  Color(app.dark ? 0x8C0B1130 : 0x330B1130),
                  last ? ground : const Color(0xFF0B1130),
                ]),
          ),
        ),
      ),
      Column(children: [
        SizedBox(
          height: _sign,
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(
                child: CustomPaint(
                    painter: _RoadPainter(enter, .5, .5, done || !here && app.doneIn(units.first) > 0, from: first ? .5 : 0))),
            _signpost(context, story, done),
          ]),
        ),
        for (var i = 0; i < units.length; i++)
          _Stop(units[i], place: i, count: units.length, isNext: units[i] == next, end: last && i == units.length - 1),
      ]),
    ]);
  }

  Widget _signpost(BuildContext context, Article? a, bool done) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 34),
        child: Press(
          onTap: a == null ? null : () => push(context, ArticlePage(a)),
          face: levelColor(level),
          edge: Color.lerp(levelColor(level), Colors.black, .4)!,
          depth: 5,
          radius: 22,
          padding: const EdgeInsets.fromLTRB(16, 10, 14, 11),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${app.t('journey_stop')} $number',
                    style: const TextStyle(fontSize: 13, height: 1.2, fontWeight: FontWeight.w700, color: Color(0xE6FFFFFF))),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(a == null ? '' : a.zh, style: brush(33, color: Colors.white)),
                ),
                Text(a == null ? '' : app.tr(a.t),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, height: 1.2, fontWeight: FontWeight.w700, color: Colors.white)),
              ]),
            ),
            const SizedBox(width: 10),
            Icon(done ? Icons.verified_rounded : Icons.photo_camera_back_rounded,
                color: done ? gold : Colors.white, size: 32),
          ]),
        ),
      );
}

class _Stop extends StatelessWidget {
  const _Stop(this.unit, {required this.place, required this.count, required this.isNext, required this.end});
  final Unit unit;
  final int place, count;
  final bool isNext, end;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, x = _x(place, w);
        final before = place == 0 ? .5 : (_x(place - 1, 1) + _x(place, 1)) / 2;
        final after = place == count - 1 ? (.5 + _x(place, 1)) / 2 : (_x(place + 1, 1) + _x(place, 1)) / 2;
        final n = app.doneIn(unit), full = n == unit.lessons;
        final left = _bend[place % 4] > 0; // the label stands on the wide side
        final color = levelColor(unit.level);
        return SizedBox(
          height: _stop,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
                child: CustomPaint(painter: _RoadPainter(before, x / w, after, full || n > 0, to: end ? .5 : 1))),
            Positioned(
              left: x - 50,
              top: _stop / 2 - 50,
              child: Semantics(
                label: app.tr(unit.t),
                child: SizedBox(
                  width: 100,
                  height: 100,
                  child: Stack(alignment: Alignment.center, children: [
                    CustomPaint(size: const Size(100, 100), painter: _Ring(unit.lessons, n)),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => push(context, UnitScreen(unit)),
                      child: _badge(color, full),
                    ),
                    if (full)
                      const Positioned(
                        right: 4,
                        bottom: 6,
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: gold, shape: BoxShape.circle),
                          child: Padding(padding: EdgeInsets.all(3), child: Icon(Icons.check_rounded, size: 18, color: night)),
                        ),
                      ),
                  ]),
                ),
              ),
            ),
            Positioned(
              top: 0,
              height: _stop,
              left: left ? 12 : x + 56,
              right: left ? w - x + 56 : 10,
              child: IgnorePointer(child: _label(left)),
            ),
          ]),
        );
      });

  /// Every level has its own form: a pearl, a tile, a hexagon, a shield, a star.
  Widget _badge(Color color, bool full) {
    final top = Color.lerp(color, Colors.white, .28)!;
    return SizedBox(
      width: 72,
      height: 72,
      child: CustomPaint(
        painter: _BadgePainter(unit.level, isNext ? const Color(0xFFFFD36B) : top, isNext ? const Color(0xFFF08A00) : color),
        child: Center(child: Icon(unitIcon(unit), size: 33, color: isNext ? night : Colors.white)),
      ),
    );
  }

  Widget _label(bool left) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: left ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (isNext)
            Container(
              margin: const EdgeInsets.only(bottom: 5),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
              decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(12)),
              child: Text(app.t('start'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: night)),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(color: const Color(0xCC0B1130), borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: left ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
              Text(unit.zh, maxLines: 1, overflow: TextOverflow.ellipsis, style: hanzi(16, color: gold)),
              Text(app.tr(unit.t),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: left ? TextAlign.right : TextAlign.left,
                  style: const TextStyle(fontSize: 14, height: 1.2, fontWeight: FontWeight.w700, color: Colors.white)),
            ]),
          ),
        ],
      );
}

/// A piece of road from the top edge through the stop to the bottom edge.
/// Neighbours meet in the middle with the same direction, so it is one line.
class _RoadPainter extends CustomPainter {
  _RoadPainter(this.before, this.x, this.after, this.walked, {this.from = 0, this.to = 1});
  final double before, x, after, from, to;
  final bool walked;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, c = Offset(x * w, h / 2);
    final path = Path();
    if (from == 0) {
      // The road goes on along the neighbour's curve, so the pieces join.
      final n = (before * 2 - x) * w;
      path
        ..moveTo(n, -h / 2)
        ..quadraticBezierTo(n, -h * .14, before * w, 0)
        ..quadraticBezierTo(c.dx, h * .14, c.dx, c.dy);
    } else {
      path.moveTo(c.dx, c.dy);
    }
    if (to == 1) {
      final n = (after * 2 - x) * w;
      path
        ..quadraticBezierTo(c.dx, h * .86, after * w, h)
        ..quadraticBezierTo(n, h * 1.14, n, h * 1.5);
    }
    Paint pen(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..drawPath(path, pen(const Color(0x660B1130), 34))
      ..drawPath(path, pen(const Color(0xFFFFF3DC), 25))
      ..drawPath(path, pen(walked ? gold : const Color(0xFFE2CFAE), 17));
    final dash = pen(walked ? const Color(0xFFB4610A) : Colors.white, 3);
    for (final m in path.computeMetrics()) {
      for (var d = 6.0; d < m.length; d += 22) {
        canvas.drawPath(m.extractPath(d, d + 11), dash);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.walked != walked || old.x != x || old.before != before || old.after != after || old.to != to;
}

class _BadgePainter extends CustomPainter {
  _BadgePainter(this.level, this.top, this.bottom);
  final int level;
  final Color top, bottom;

  Path _shape(Rect r) {
    Path polygon(List<Offset> p) => Path()..addPolygon([for (final o in p) Offset(r.left + o.dx * r.width, r.top + o.dy * r.height)], true);
    return switch (level) {
      1 => Path()..addOval(r),
      2 => Path()..addRRect(RRect.fromRectAndRadius(r.deflate(3), const Radius.circular(20))),
      3 => polygon(const [Offset(.5, 0), Offset(.95, .25), Offset(.95, .75), Offset(.5, 1), Offset(.05, .75), Offset(.05, .25)]),
      4 => polygon(const [
          Offset(.29, .02), Offset(.71, .02), Offset(.98, .29), Offset(.98, .71),
          Offset(.71, .98), Offset(.29, .98), Offset(.02, .71), Offset(.02, .29),
        ]),
      _ => polygon(const [
          Offset(.5, 0), Offset(.64, .13), Offset(.83, .1), Offset(.86, .29), Offset(1, .42), Offset(.9, .58),
          Offset(.93, .77), Offset(.75, .83), Offset(.65, 1), Offset(.5, .91), Offset(.35, 1), Offset(.25, .83),
          Offset(.07, .77), Offset(.1, .58), Offset(0, .42), Offset(.14, .29), Offset(.17, .1), Offset(.36, .13),
        ]),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final shape = _shape(r);
    final edge = Paint()
      ..color = Color.lerp(bottom, Colors.black, .45)!
      ..strokeWidth = 5
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawShadow(shape, Colors.black, 6, false);
    canvas.drawPath(shape.shift(const Offset(0, 4)), edge);
    canvas.drawPath(shape.shift(const Offset(0, 4)), Paint()..color = edge.color);
    canvas.drawPath(
        shape,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [top, bottom])
              .createShader(r));
    canvas.drawPath(
        shape,
        Paint()
          ..color = const Color(0xE6FFFFFF)
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(_BadgePainter old) => old.level != level || old.top != top || old.bottom != bottom;
}

/// One piece of the ring for every lesson of the topic.
class _Ring extends CustomPainter {
  _Ring(this.lessons, this.done);
  final int lessons, done;

  @override
  void paint(Canvas canvas, Size size) {
    const full = 6.28318, start = -1.5708;
    final gap = lessons > 1 ? .2 : 0.0;
    final rect = (Offset.zero & size).deflate(4);
    canvas.drawCircle(rect.center, rect.width / 2, Paint()..color = const Color(0x8C0B1130));
    for (var i = 0; i < lessons; i++) {
      canvas.drawArc(
          rect,
          start + full * i / lessons + gap / 2,
          full / lessons - gap,
          false,
          Paint()
            ..color = i < done ? gold : const Color(0x73FFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(_Ring old) => old.done != done || old.lessons != lessons;
}
