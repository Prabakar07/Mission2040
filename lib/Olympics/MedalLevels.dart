  import 'package:dietplanner/Olympics/OlympicLoader.dart';
  import 'package:flutter/material.dart';
  import 'package:dietplanner/Services/Services.dart';
  import 'package:google_fonts/google_fonts.dart';
  import 'dart:math' as math;
  class Medallevels extends StatefulWidget {
    final String event;
    final int year;
    final String season;
    const Medallevels({
      super.key,
      required this.event,
      required this.year,
      required this.season,
    });
    @override
    State<Medallevels> createState() => _MedallevelsState();
  }
  class _MedallevelsState extends State<Medallevels> with TickerProviderStateMixin {
    bool _isLoading = true;

    List<Map<String, dynamic>> medalists = [];
    List<Map<String, String>> countries = [
      {"name": "Afghanistan", "flag": "assets/flags/1x1/af.png"},
  {"name": "Aland Islands", "flag": "assets/flags/1x1/ax.png"},
  {"name": "Albania", "flag": "assets/flags/1x1/al.png"},
  {"name": "Algeria", "flag": "assets/flags/1x1/dz.png"},
  {"name": "American Samoa", "flag": "assets/flags/1x1/as.png"},
  {"name": "Andorra", "flag": "assets/flags/1x1/ad.png"},
  {"name": "Angola", "flag": "assets/flags/1x1/ao.png"},
  {"name": "Anguilla", "flag": "assets/flags/1x1/ai.png"},
  {"name": "Antarctica", "flag": "assets/flags/1x1/aq.png"},
  {"name": "Antigua and Barbuda", "flag": "assets/flags/1x1/ag.png"},
  {"name": "Argentina", "flag": "assets/flags/1x1/ar.png"},
  {"name": "Armenia", "flag": "assets/flags/1x1/am.png"},
  {"name": "Aruba", "flag": "assets/flags/1x1/aw.png"},
  {"name": "Ascension Island", "flag": "assets/flags/1x1/sh-ac.png"},
  {"name": "Association of Southeast Asian Nations", "flag": "assets/flags/1x1/asean.png"},
  {"name": "Australia", "flag": "assets/flags/1x1/au.png"},
  {"name": "Austria", "flag": "assets/flags/1x1/at.png"},
  {"name": "Azerbaijan", "flag": "assets/flags/1x1/az.png"},
  {"name": "Bahamas", "flag": "assets/flags/1x1/bs.png"},
  {"name": "Bahrain", "flag": "assets/flags/1x1/bh.png"},
  {"name": "Bangladesh", "flag": "assets/flags/1x1/bd.png"},
  {"name": "Barbados", "flag": "assets/flags/1x1/bb.png"},
  {"name": "Basque Country", "flag": "assets/flags/1x1/es-pv.png"},
  {"name": "Belarus", "flag": "assets/flags/1x1/by.png"},
  {"name": "Belgium", "flag": "assets/flags/1x1/be.png"},
  {"name": "Belize", "flag": "assets/flags/1x1/bz.png"},
  {"name": "Benin", "flag": "assets/flags/1x1/bj.png"},
  {"name": "Bermuda", "flag": "assets/flags/1x1/bm.png"},
  {"name": "Bhutan", "flag": "assets/flags/1x1/bt.png"},
  {"name": "Bolivia", "flag": "assets/flags/1x1/bo.png"},
  {"name": "Bonaire, Sint Eustatius and Saba", "flag": "assets/flags/1x1/bq.png"},
  {"name": "Bosnia and Herzegovina", "flag": "assets/flags/1x1/ba.png"},
  {"name": "Botswana", "flag": "assets/flags/1x1/bw.png"},
  {"name": "Bouvet Island", "flag": "assets/flags/1x1/bv.png"},
  {"name": "Brazil", "flag": "assets/flags/1x1/br.png"},
  {"name": "British Indian Ocean Territory", "flag": "assets/flags/1x1/io.png"},
  {"name": "Brunei Darussalam", "flag": "assets/flags/1x1/bn.png"},
  {"name": "Bulgaria", "flag": "assets/flags/1x1/bg.png"},
  {"name": "Burkina Faso", "flag": "assets/flags/1x1/bf.png"},
  {"name": "Burundi", "flag": "assets/flags/1x1/bi.png"},
  {"name": "Cabo Verde", "flag": "assets/flags/1x1/cv.png"},
  {"name": "Cambodia", "flag": "assets/flags/1x1/kh.png"},
  {"name": "Cameroon", "flag": "assets/flags/1x1/cm.png"},
  {"name": "Canada", "flag": "assets/flags/1x1/ca.png"},
  {"name": "Canary Islands", "flag": "assets/flags/1x1/ic.png"},
  {"name": "Catalonia", "flag": "assets/flags/1x1/es-ct.png"},
  {"name": "Cayman Islands", "flag": "assets/flags/1x1/ky.png"},
  {"name": "Central African Republic", "flag": "assets/flags/1x1/cf.png"},
  {"name": "Central European Free Trade Agreement", "flag": "assets/flags/1x1/cefta.png"},
  {"name": "Chad", "flag": "assets/flags/1x1/td.png"},
  {"name": "Chile", "flag": "assets/flags/1x1/cl.png"},
  {"name": "China", "flag": "assets/flags/1x1/cn.png"},
  {"name": "Christmas Island", "flag": "assets/flags/1x1/cx.png"},
  {"name": "Clipperton Island", "flag": "assets/flags/1x1/cp.png"},
  {"name": "Cocos (Keeling) Islands", "flag": "assets/flags/1x1/cc.png"},
  {"name": "Colombia", "flag": "assets/flags/1x1/co.png"},
  {"name": "Comoros", "flag": "assets/flags/1x1/km.png"},
  {"name": "Cook Islands", "flag": "assets/flags/1x1/ck.png"},
  {"name": "Costa Rica", "flag": "assets/flags/1x1/cr.png"},
  {"name": "Croatia", "flag": "assets/flags/1x1/hr.png"},
  {"name": "Cuba", "flag": "assets/flags/1x1/cu.png"},
  {"name": "Curaçao", "flag": "assets/flags/1x1/cw.png"},
  {"name": "Cyprus", "flag": "assets/flags/1x1/cy.png"},
  {"name": "Czech Republic", "flag": "assets/flags/1x1/cz.png"},
  {"name": "Côte d'Ivoire", "flag": "assets/flags/1x1/ci.png"},
  {"name": "Democratic Republic of the Congo", "flag": "assets/flags/1x1/cd.png"},
  {"name": "Denmark", "flag": "assets/flags/1x1/dk.png"},
  {"name": "Diego Garcia", "flag": "assets/flags/1x1/dg.png"},
  {"name": "Djibouti", "flag": "assets/flags/1x1/dj.png"},
  {"name": "Dominica", "flag": "assets/flags/1x1/dm.png"},
  {"name": "Dominican Republic", "flag": "assets/flags/1x1/do.png"},
  {"name": "East African Community", "flag": "assets/flags/1x1/eac.png"},
  {"name": "Ecuador", "flag": "assets/flags/1x1/ec.png"},
  {"name": "Egypt", "flag": "assets/flags/1x1/eg.png.indd"},
  {"name": "El Salvador", "flag": "assets/flags/1x1/sv.png"},
  {"name": "England", "flag": "assets/flags/1x1/gb-eng.png"},
  {"name": "Equatorial Guinea", "flag": "assets/flags/1x1/gq.png"},
  {"name": "Eritrea", "flag": "assets/flags/1x1/er.png"},
  {"name": "Estonia", "flag": "assets/flags/1x1/ee.png"},
  {"name": "Eswatini", "flag": "assets/flags/1x1/sz.png"},
  {"name": "Ethiopia", "flag": "assets/flags/1x1/et.png"},
  {"name": "Europe", "flag": "assets/flags/1x1/eu.png"},
  {"name": "Falkland Islands", "flag": "assets/flags/1x1/fk.png"},
  {"name": "Faroe Islands", "flag": "assets/flags/1x1/fo.png"},
  {"name": "Federated States of Micronesia", "flag": "assets/flags/1x1/fm.png"},
  {"name": "Fiji", "flag": "assets/flags/1x1/fj.png"},
  {"name": "Finland", "flag": "assets/flags/1x1/fi.png"},
  {"name": "France", "flag": "assets/flags/1x1/fr.png"},
  {"name": "French Guiana", "flag": "assets/flags/1x1/gf.png"},
  {"name": "French Polynesia", "flag": "assets/flags/1x1/pf.png"},
  {"name": "French Southern Territories", "flag": "assets/flags/1x1/tf.png"},
  {"name": "Gabon", "flag": "assets/flags/1x1/ga.png"},
  {"name": "Galicia", "flag": "assets/flags/1x1/es-ga.png"},
  {"name": "Gambia", "flag": "assets/flags/1x1/gm.png"},
  {"name": "Georgia", "flag": "assets/flags/1x1/ge.png"},
  {"name": "Germany", "flag": "assets/flags/1x1/de.png"},
  {"name": "Ghana", "flag": "assets/flags/1x1/gh.png"},
  {"name": "Gibraltar", "flag": "assets/flags/1x1/gi.png"},
  {"name": "Greece", "flag": "assets/flags/1x1/gr.png"},
  {"name": "Greenland", "flag": "assets/flags/1x1/gl.png"},
  {"name": "Grenada", "flag": "assets/flags/1x1/gd.png"},
  {"name": "Guadeloupe", "flag": "assets/flags/1x1/gp.png"},
  {"name": "Guam", "flag": "assets/flags/1x1/gu.png"},
  {"name": "Guatemala", "flag": "assets/flags/1x1/gt.png"},
  {"name": "Guernsey", "flag": "assets/flags/1x1/gg.png"},
  {"name": "Guinea", "flag": "assets/flags/1x1/gn.png"},
  {"name": "Guinea-Bissau", "flag": "assets/flags/1x1/gw.png"},
  {"name": "Guyana", "flag": "assets/flags/1x1/gy.png"},
  {"name": "Haiti", "flag": "assets/flags/1x1/ht.png"},
  {"name": "Heard Island and McDonald Islands", "flag": "assets/flags/1x1/hm.png"},
  {"name": "Holy See", "flag": "assets/flags/1x1/va.png"},
  {"name": "Honduras", "flag": "assets/flags/1x1/hn.png"},
  {"name": "Hong Kong", "flag": "assets/flags/1x1/hk.png"},
  {"name": "Hungary", "flag": "assets/flags/1x1/hu.png"},
  {"name": "Iceland", "flag": "assets/flags/1x1/is.png"},
  {"name": "India", "flag": "assets/flags/1x1/in.png"},
  {"name": "Indonesia", "flag": "assets/flags/1x1/id.png"},
  {"name": "Iran", "flag": "assets/flags/1x1/ir.png"},
  {"name": "Iraq", "flag": "assets/flags/1x1/iq.png"},
  {"name": "Ireland", "flag": "assets/flags/1x1/ie.png"},
  {"name": "Isle of Man", "flag": "assets/flags/1x1/im.png"},
  {"name": "Israel", "flag": "assets/flags/1x1/il.png"},
  {"name": "Italy", "flag": "assets/flags/1x1/it.png"},
  {"name": "Jamaica", "flag": "assets/flags/1x1/jm.png"},
  {"name": "Japan", "flag": "assets/flags/1x1/jp.png"},
  {"name": "Jersey", "flag": "assets/flags/1x1/je.png"},
  {"name": "Jordan", "flag": "assets/flags/1x1/jo.png"},
  {"name": "Kazakhstan", "flag": "assets/flags/1x1/kz.png"},
  {"name": "Kenya", "flag": "assets/flags/1x1/ke.png"},
  {"name": "Kiribati", "flag": "assets/flags/1x1/ki.png"},
  {"name": "Kosovo", "flag": "assets/flags/1x1/xk.png"},
  {"name": "Kuwait", "flag": "assets/flags/1x1/kw.png"},
  {"name": "Kyrgyzstan", "flag": "assets/flags/1x1/kg.png"},
  {"name": "Laos", "flag": "assets/flags/1x1/la.png"},
  {"name": "Latvia", "flag": "assets/flags/1x1/lv.png"},
  {"name": "League of Arab States", "flag": "assets/flags/1x1/arab.png"},
  {"name": "Lebanon", "flag": "assets/flags/1x1/lb.png"},
  {"name": "Lesotho", "flag": "assets/flags/1x1/ls.png"},
  {"name": "Liberia", "flag": "assets/flags/1x1/lr.png"},
  {"name": "Libya", "flag": "assets/flags/1x1/ly.png"},
  {"name": "Liechtenstein", "flag": "assets/flags/1x1/li.png"},
  {"name": "Lithuania", "flag": "assets/flags/1x1/lt.png"},
  {"name": "Luxembourg", "flag": "assets/flags/1x1/lu.png"},
  {"name": "Macau", "flag": "assets/flags/1x1/mo.png"},
  {"name": "Madagascar", "flag": "assets/flags/1x1/mg.png"},
  {"name": "Malawi", "flag": "assets/flags/1x1/mw.png"},
  {"name": "Malaysia", "flag": "assets/flags/1x1/my.png"},
  {"name": "Maldives", "flag": "assets/flags/1x1/mv.png"},
  {"name": "Mali", "flag": "assets/flags/1x1/ml.png"},
  {"name": "Malta", "flag": "assets/flags/1x1/mt.png"},
  {"name": "Marshall Islands", "flag": "assets/flags/1x1/mh.png"},
  {"name": "Martinique", "flag": "assets/flags/1x1/mq.png"},
  {"name": "Mauritania", "flag": "assets/flags/1x1/mr.png"},
  {"name": "Mauritius", "flag": "assets/flags/1x1/mu.png"},
  {"name": "Mayotte", "flag": "assets/flags/1x1/yt.png"},
  {"name": "Mexico", "flag": "assets/flags/1x1/mx.png"},
  {"name": "Moldova", "flag": "assets/flags/1x1/md.png"},
  {"name": "Monaco", "flag": "assets/flags/1x1/mc.png"},
  {"name": "Mongolia", "flag": "assets/flags/1x1/mn.png"},
  {"name": "Montenegro", "flag": "assets/flags/1x1/me.png"},
  {"name": "Montserrat", "flag": "assets/flags/1x1/ms.png"},
  {"name": "Morocco", "flag": "assets/flags/1x1/ma.png"},
  {"name": "Mozambique", "flag": "assets/flags/1x1/mz.png"},
  {"name": "Myanmar", "flag": "assets/flags/1x1/mm.png"},
  {"name": "Namibia", "flag": "assets/flags/1x1/na.png"},
  {"name": "Nauru", "flag": "assets/flags/1x1/nr.png"},
  {"name": "Nepal", "flag": "assets/flags/1x1/np.png"},
  {"name": "Netherlands", "flag": "assets/flags/1x1/nl.png"},
  {"name": "New Caledonia", "flag": "assets/flags/1x1/nc.png"},
  {"name": "New Zealand", "flag": "assets/flags/1x1/nz.png"},
  {"name": "Nicaragua", "flag": "assets/flags/1x1/ni.png"},
  {"name": "Niger", "flag": "assets/flags/1x1/ne.png"},
  {"name": "Nigeria", "flag": "assets/flags/1x1/ng.png"},
  {"name": "Niue", "flag": "assets/flags/1x1/nu.png"},
  {"name": "Norfolk Island", "flag": "assets/flags/1x1/nf.png"},
  {"name": "North Korea", "flag": "assets/flags/1x1/kp.png"},
  {"name": "North Macedonia", "flag": "assets/flags/1x1/mk.png"},
  {"name": "Northern Ireland", "flag": "assets/flags/1x1/gb-nir.png"},
  {"name": "Northern Mariana Islands", "flag": "assets/flags/1x1/mp.png"},
  {"name": "Norway", "flag": "assets/flags/1x1/no.png"},
  {"name": "Oman", "flag": "assets/flags/1x1/om.png"},
  {"name": "Pacific Community", "flag": "assets/flags/1x1/pc.png"},
  {"name": "Pakistan", "flag": "assets/flags/1x1/pk.png"},
  {"name": "Palau", "flag": "assets/flags/1x1/pw.png"},
  {"name": "Panama", "flag": "assets/flags/1x1/pa.png"},
  {"name": "Papua New Guinea", "flag": "assets/flags/1x1/pg.png"},
  {"name": "Paraguay", "flag": "assets/flags/1x1/py.png"},
  {"name": "Peru", "flag": "assets/flags/1x1/pe.png"},
  {"name": "Philippines", "flag": "assets/flags/1x1/ph.png"},
  {"name": "Pitcairn", "flag": "assets/flags/1x1/pn.png"},
  {"name": "Poland", "flag": "assets/flags/1x1/pl.png"},
  {"name": "Portugal", "flag": "assets/flags/1x1/pt.png"},
  {"name": "Puerto Rico", "flag": "assets/flags/1x1/pr.png"},
  {"name": "Qatar", "flag": "assets/flags/1x1/qa.png"},
  {"name": "Republic of the Congo", "flag": "assets/flags/1x1/cg.png"},
  {"name": "Romania", "flag": "assets/flags/1x1/ro.png"},
  {"name": "Russia", "flag": "assets/flags/1x1/ru.png"},
  {"name": "Rwanda", "flag": "assets/flags/1x1/rw.png"},
  {"name": "Réunion", "flag": "assets/flags/1x1/re.png"},
  {"name": "Saint Barthélemy", "flag": "assets/flags/1x1/bl.png"},
  {"name": "Saint Helena", "flag": "assets/flags/1x1/sh-hl.png"},
  {"name": "Saint Helena, Ascension and Tristan da Cunha", "flag": "assets/flags/1x1/sh.png"},
  {"name": "Saint Kitts and Nevis", "flag": "assets/flags/1x1/kn.png"},
  {"name": "Saint Lucia", "flag": "assets/flags/1x1/lc.png"},
  {"name": "Saint Martin", "flag": "assets/flags/1x1/mf.png"},
  {"name": "Saint Pierre and Miquelon", "flag": "assets/flags/1x1/pm.png"},
  {"name": "Saint Vincent and the Grenadines", "flag": "assets/flags/1x1/vc.png"},
  {"name": "Samoa", "flag": "assets/flags/1x1/ws.png"},
  {"name": "San Marino", "flag": "assets/flags/1x1/sm.png"},
  {"name": "Sao Tome and Principe", "flag": "assets/flags/1x1/st.png"},
  {"name": "Saudi Arabia", "flag": "assets/flags/1x1/sa.png"},
  {"name": "Scotland", "flag": "assets/flags/1x1/gb-sct.png"},
  {"name": "Senegal", "flag": "assets/flags/1x1/sn.png"},
  {"name": "Serbia", "flag": "assets/flags/1x1/rs.png"},
  {"name": "Seychelles", "flag": "assets/flags/1x1/sc.png"},
  {"name": "Sierra Leone", "flag": "assets/flags/1x1/sl.png"},
  {"name": "Singapore", "flag": "assets/flags/1x1/sg.png"},
  {"name": "Sint Maarten", "flag": "assets/flags/1x1/sx.png"},
  {"name": "Slovakia", "flag": "assets/flags/1x1/sk.png"},
  {"name": "Slovenia", "flag": "assets/flags/1x1/si.png"},
  {"name": "Solomon Islands", "flag": "assets/flags/1x1/sb.png"},
  {"name": "Somalia", "flag": "assets/flags/1x1/so.png"},
  {"name": "South Africa", "flag": "assets/flags/1x1/za.png"},
  {"name": "South Georgia and the South Sandwich Islands", "flag": "assets/flags/1x1/gs.png"},
  {"name": "South Korea", "flag": "assets/flags/1x1/kr.png"},
  {"name": "South Sudan", "flag": "assets/flags/1x1/ss.png"},
  {"name": "Spain", "flag": "assets/flags/1x1/es.png"},
  {"name": "Sri Lanka", "flag": "assets/flags/1x1/lk.png"},
  {"name": "State of Palestine", "flag": "assets/flags/1x1/ps.png"},
  {"name": "Sudan", "flag": "assets/flags/1x1/sd.png"},
  {"name": "Suriname", "flag": "assets/flags/1x1/sr.png"},
  {"name": "Svalbard and Jan Mayen", "flag": "assets/flags/1x1/sj.png"},
  {"name": "Sweden", "flag": "assets/flags/1x1/se.png"},
  {"name": "Switzerland", "flag": "assets/flags/1x1/ch.png"},
  {"name": "Syria", "flag": "assets/flags/1x1/sy.png"},
  {"name": "Taiwan", "flag": "assets/flags/1x1/tw.png"},
  {"name": "Tajikistan", "flag": "assets/flags/1x1/tj.png"},
  {"name": "Tanzania", "flag": "assets/flags/1x1/tz.png"},
  {"name": "Thailand", "flag": "assets/flags/1x1/th.png"},
  {"name": "Timor-Leste", "flag": "assets/flags/1x1/tl.png"},
  {"name": "Togo", "flag": "assets/flags/1x1/tg.png"},
  {"name": "Tokelau", "flag": "assets/flags/1x1/tk.png"},
  {"name": "Tonga", "flag": "assets/flags/1x1/to.png"},
  {"name": "Trinidad and Tobago", "flag": "assets/flags/1x1/tt.png"},
  {"name": "Tristan da Cunha", "flag": "assets/flags/1x1/sh-ta.png"},
  {"name": "Tunisia", "flag": "assets/flags/1x1/tn.png"},
  {"name": "Turkmenistan", "flag": "assets/flags/1x1/tm.png"},
  {"name": "Turks and Caicos Islands", "flag": "assets/flags/1x1/tc.png"},
  {"name": "Tuvalu", "flag": "assets/flags/1x1/tv.png"},
  {"name": "Türkiye", "flag": "assets/flags/1x1/tr.png"},
  {"name": "Uganda", "flag": "assets/flags/1x1/ug.png"},
  {"name": "Ukraine", "flag": "assets/flags/1x1/ua.png"},
  {"name": "United Arab Emirates", "flag": "assets/flags/1x1/ae.png"},
  {"name": "United Kingdom", "flag": "assets/flags/1x1/gb.png"}, {"name": "Great Britain", "flag": "assets/flags/1x1/gb.png"},
  {"name": "United Nations", "flag": "assets/flags/1x1/un.png"},
  {"name": "United States Minor Outlying Islands", "flag": "assets/flags/1x1/um.png"},
  {"name": "United States of America", "flag": "assets/flags/1x1/us.png"},  {"name": "United States", "flag": "assets/flags/1x1/us.png"},
  {"name": "Unknown", "flag": "assets/flags/1x1/xx.png"},
  {"name": "Uruguay", "flag": "assets/flags/1x1/uy.png"},
  {"name": "Uzbekistan", "flag": "assets/flags/1x1/uz.png"},
  {"name": "Vanuatu", "flag": "assets/flags/1x1/vu.png"},
  {"name": "Venezuela", "flag": "assets/flags/1x1/ve.png"},
  {"name": "Vietnam", "flag": "assets/flags/1x1/vn.png"},
  {"name": "Virgin Islands (British)", "flag": "assets/flags/1x1/vg.png"},
  {"name": "Virgin Islands (U.S.)", "flag": "assets/flags/1x1/vi.png"},
  {"name": "Wales", "flag": "assets/flags/1x1/gb-wls.png"},
  {"name": "Wallis and Futuna", "flag": "assets/flags/1x1/wf.png"},
  {"name": "Western Sahara", "flag": "assets/flags/1x1/eh.png"},
  {"name": "Yemen", "flag": "assets/flags/1x1/ye.png"},
  {"name": "Zambia", "flag": "assets/flags/1x1/zm.png"},
  {"name": "Zimbabwe", "flag": "assets/flags/1x1/zw.png"}
  ];
    String? getFlagPath(String? teamName) {
      if (teamName == null) return null;
      final country = countries.firstWhere(
            (country) => country['name']?.toLowerCase() == teamName.toLowerCase(),
        orElse: () => {"flag": "assets/flags/1x1/xx.png"}, // Fallback to "Unknown" flag
      );
      return country['flag'];
    }
    List<Map<String, dynamic>> filteredMedalists = [];
    String? errorMessage;
    String selectedMedal = 'All';
    final PageController _circlePageController = PageController(
      viewportFraction: 0.3, // Show multiple circles at once
      initialPage: 0,
    );
    ValueNotifier<double> _pageNotifier = ValueNotifier<double>(0.0);
    @override
    void initState() {
      super.initState();
      _circlePageController.addListener(() {
        if (_circlePageController.hasClients && _circlePageController.position.haveDimensions) {
          _pageNotifier.value = _circlePageController.page ?? 0.0;
        }
      });
      _fetchMedalists();
    }

    Future<void> _fetchMedalists() async {
      setState(() {
        _isLoading = true;
        errorMessage = null;
      });
      try {
        final response = await Services.fetchMedalistsByEvent(
          event: widget.event,
          year: widget.year,
          season: widget.season,
        );
        setState(() {
          medalists = List<Map<String, dynamic>>.from(response['data']);
          filteredMedalists = medalists;
          _isLoading = false;
        });
        _applyFilters();
      } catch (e) {
        setState(() {
          _isLoading = false;
          errorMessage = 'Failed to load medalists: $e';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load medalists')),
        );
      }
    }

    void _applyFilters() {
      setState(() {
        filteredMedalists = medalists.where((medalist) {
          bool medalMatch = selectedMedal == 'All' || medalist['Medal'] == selectedMedal;
          return medalMatch;
        }).toList();

        final medalPriority = {'Gold': 1, 'Silver': 2, 'Bronze': 3};
        filteredMedalists.sort((a, b) {
          int priorityA = medalPriority[a['Medal']] ?? 4;
          int priorityB = medalPriority[b['Medal']] ?? 4;
          return priorityA.compareTo(priorityB);
        });
      });
    }

    List<String> _getMedalOptions() {
      return ['All', 'Gold', 'Silver', 'Bronze'];
    }

    @override
    void dispose() {
      _circlePageController.dispose();
      _pageNotifier.dispose();
      super.dispose();
    }

    Widget _getMedalIcon(String? medal) {
      switch (medal) {
        case 'Gold':
          return Center(
            child: Text(
              "GOLD",
              style: GoogleFonts.roboto(
                textStyle: TextStyle(
                  fontSize: 15,
                  color: Colors.black,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          );
        case 'Silver':
          return Center(
            child: Text(
              "SILVER",
              style: GoogleFonts.roboto(
                textStyle: TextStyle(
                  fontSize: 15,
                  color: Colors.black,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          );
        case 'Bronze':
          return Center(
            child: Text(
              "BRONZE",
              style: GoogleFonts.roboto(
                textStyle: TextStyle(
                  fontSize: 15,
                  color: Colors.black,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          );
        default:
          return SizedBox.shrink();
      }
    }

    Color _getMedalBackgroundColor(String? medal) {
      switch (medal?.toLowerCase()) {
        case 'gold':
          return Color(0xFFFCC861);
        case 'silver':
          return Color(0xFFC0C0C0);
        case 'bronze':
          return Color(0xFFDCB386);
        default:
          return Colors.grey[100]!;
      }
    }

    Widget _buildFilterDropdown({
      required ThemeData theme,
      required String value,
      required List<String> items,
      required ValueChanged<String?> onChanged,
    }) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 0.0),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(50.0),
        ),
        child: DropdownButton<String>(
          value: value,
          dropdownColor: theme.cardColor,
          isExpanded: true,
          underline: SizedBox.shrink(),
          style: GoogleFonts.roboto(
            textStyle: TextStyle(
              fontSize: 16,
              color: theme.primaryColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          icon: Icon(Icons.filter_list, color: theme.primaryColor),
          items: items.map((item) {
            return DropdownMenuItem(value: item, child: Text(item));
          }).toList(),
          onChanged: onChanged,
        ),
      );
    }

    Widget _buildMedalCircle(String medal, Color color) {
      bool isSelected = selectedMedal == medal;
      return GestureDetector(
        onTap: () {
          setState(() {
            selectedMedal = medal;
          });
          _applyFilters();
          int pageIndex = _getMedalOptions().indexOf(medal);
          _circlePageController.animateToPage(
            pageIndex,
            duration: Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          );
        },
        child: AnimatedContainer(
          duration: Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: isSelected ? 8 : 4,
                offset: Offset(0, isSelected ? 4 : 2),
              ),
            ],
          ),
          child: Center(
            child: Text(
              medal.toUpperCase(),
              style: GoogleFonts.roboto(
                textStyle: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: medal == 'All' ? Colors.white : Colors.black87,
                ),
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    Widget buildListView(BuildContext context, ThemeData theme, List<Map<String, dynamic>> filteredMedalists, String selectedMedal) {
      return ListView.separated(
        key: ValueKey(selectedMedal),
        padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        itemCount: filteredMedalists.length,
        separatorBuilder: (context, index) => SizedBox(height: 8),
        itemBuilder: (context, index) {
          final medalist = filteredMedalists[index];
          final flagPath = getFlagPath(medalist['Team']);

          return InkWell(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Selected: ${medalist['Name']}'),
                ),
              );
            },
            borderRadius: BorderRadius.circular(12),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  image: flagPath != null
                      ? DecorationImage(
                    image: AssetImage(flagPath),
                    fit: BoxFit.fill, 
                    opacity: 0.1,
                    colorFilter: ColorFilter.mode(
                      theme.cardColor,
                      BlendMode.dstATop,
                    ),
                  )
                      : null,
                  color: flagPath == null ? theme.cardColor : null,
                ),
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 100,
                        width: 100,
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _getMedalBackgroundColor(medalist['Medal']),
                        ),
                        child: _getMedalIcon(medalist['Medal']),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              medalist['Name'] ?? 'Unknown',
                              style: GoogleFonts.roboto(
                                textStyle: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: theme.primaryColor,
                                ),
                              ),
                            ),
                            SizedBox(height: 6),
                            Row(
                              children: [
                                flagPath != null
                                    ? Image.asset(
                                  flagPath,
                                  width: 34,
                                  height: 18,
                                  fit: BoxFit.fill,
                                  errorBuilder: (context, error, stackTrace) => Icon(
                                    Icons.flag,
                                    size: 16,
                                    color: Colors.grey[600],
                                  ),
                                )
                                    : Icon(
                                  Icons.flag,
                                  size: 16,
                                  color: Colors.grey[600],
                                ),
                                SizedBox(width: 4),
                                Text(
                                  medalist['Team'] ?? 'Unknown',
                                  style: TextStyle(
                                    fontSize: 20,
                                    color: theme.primaryColor.withOpacity(0.6),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(Icons.person_outline, size: 16, color:theme.primaryColor),
                                SizedBox(width: 4),
                                Text(
                                  'Age: ${medalist['Age'] ?? 'N/A'}',
                                  style: TextStyle(fontSize: 14, color: theme.primaryColor),
                                ),
                                SizedBox(width: 12),
                                Icon(Icons.height, size: 16, color: theme.primaryColor),
                                SizedBox(width: 4),
                                Text(
                                  '${medalist['Height'] ?? 'N/A'} cm',
                                  style: TextStyle(fontSize: 14, color: theme.primaryColor),
                                ),
                                SizedBox(width: 12),
                                Icon(Icons.monitor_weight, size: 16, color: theme.primaryColor),
                                SizedBox(width: 4),
                                Text(
                                  '${medalist['Weight'] ?? 'N/A'} kg',
                                  style: TextStyle(fontSize: 14, color: theme.primaryColor),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    }

    @override
    Widget build(BuildContext context) {
      final theme = Theme.of(context);
      return SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          body: Column(
            children: [
              Padding(
                padding: EdgeInsets.only(top: 60.0, bottom: 12.0, left: 16.0, right: 16.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      icon: Icon(Icons.chevron_left),
                      onPressed: () {
                        Navigator.pop(context);
                      },
                    ),
                    Expanded(
                      child: Text(
                        widget.event,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.oswald(
                          textStyle: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: theme.primaryColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Filter by Medal',
                          style: GoogleFonts.roboto(
                            textStyle: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: theme.textTheme.bodyLarge?.color,
                            ),
                          ),
                        ),
                        SizedBox(height: 4),
                        _buildFilterDropdown(
                          theme: theme,
                          value: selectedMedal,
                          items: _getMedalOptions(),
                          onChanged: (value) {
                            setState(() {
                              selectedMedal = value!;
                              int pageIndex = _getMedalOptions().indexOf(value);
                              _circlePageController.animateToPage(
                                pageIndex,
                                duration: Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              );
                            });
                            _applyFilters();
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 0.0),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                        child: Text(
                          'Total Medalists: ${filteredMedalists.length}',
                          style: GoogleFonts.roboto(
                            textStyle: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: theme.primaryColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _isLoading
                    ? Center(child: OlympicRingsLoader())
                    : errorMessage != null
                    ? Center(
                  child: Text(
                    errorMessage!,
                    style: TextStyle(color: Colors.red, fontSize: 16),
                  ),
                )
                    : filteredMedalists.isEmpty
                    ? Center(
                  child: Text(
                    'No medalists found for ${widget.event}',
                    style: GoogleFonts.roboto(
                      textStyle: TextStyle(
                        fontSize: 16,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                  ),
                )
                    : AnimatedSwitcher(
                  duration: Duration(milliseconds: 300),
                  transitionBuilder: (Widget child, Animation<double> animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: child,
                    );
                  },
                  child: buildListView(context, theme, filteredMedalists, selectedMedal),
                ),
              ),
              Container(
                height: 120,
                child: ValueListenableBuilder<double>(
                  valueListenable: _pageNotifier,
                  builder: (context, page, __) {
                    return PageView.builder(
                      controller: _circlePageController,
                      itemCount: 4,
                      itemBuilder: (context, index) {
                        String medal;
                        Color color;
                        switch (index) {
                          case 0:
                            medal = 'All';
                            color = Color(0xFF0A290B);
                            break;
                          case 1:
                            medal = 'Silver';
                            color = Color(0xFFC0C0C0);
                            break;
                          case 2:
                            medal = 'Gold';
                            color = Color(0xFFFCC861);
                            break;
                          case 3:
                            medal = 'Bronze';
                            color = Color(0xFFDCB386);
                            break;
                          default:
                            medal = 'All';
                            color = Color(0xFF0A290B);
                        }
                        double distanceFromCenter = (index - page).abs();
                        double scale = 0.2 + (0.5 * (1 - math.min(distanceFromCenter, 1.5)));
                        return Padding(
                          padding: EdgeInsets.symmetric(horizontal: 0.0),
                          child: Transform.scale(
                            scale: scale,
                            child: _buildMedalCircle(medal, color),
                          ),
                        );
                      },
                      onPageChanged: (index) {
                        String newMedal;
                        switch (index) {
                          case 0:
                            newMedal = 'All';
                            break;
                          case 1:
                            newMedal = 'Silver';
                            break;
                          case 2:
                            newMedal = 'Gold';
                            break;
                          case 3:
                            newMedal = 'Bronze';
                            break;
                          default:
                            newMedal = 'All';
                        }
                        setState(() {
                          selectedMedal = newMedal;
                        });
                        _applyFilters();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    }
  }