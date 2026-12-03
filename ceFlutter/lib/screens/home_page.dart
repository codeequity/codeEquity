import 'dart:convert';                   // json encode/decode, b64 coding
import 'dart:math';               
import 'package:flutter/services.dart';  // orientation
import 'package:flutter/material.dart';
import 'package:collection/collection.dart';  // firstwhereornull

import 'package:ceFlutter/app_state_container.dart';

import 'package:ceFlutter/utils/widgetUtils.dart';
import 'package:ceFlutter/utils/ceUtils.dart';
import 'package:ceFlutter/utils/awsUtils.dart';
import 'package:ceFlutter/utils/profileService.dart';

import 'package:ceFlutter/models/app_state.dart';
import 'package:ceFlutter/models/CEVenture.dart';
import 'package:ceFlutter/models/CEProject.dart';

import 'package:ceFlutter/screens/add_host_page.dart';
import 'package:ceFlutter/screens/project_page.dart';
import 'package:ceFlutter/screens/profile_page.dart';
import 'package:ceFlutter/screens/activity_panel.dart';
import 'package:ceFlutter/screens/approval_panel.dart';

class CEHomePage extends StatefulWidget {
   CEHomePage({Key? key}) : super(key: key);

  @override
  _CEHomeState createState() => _CEHomeState();
}

class _CEHomeState extends State<CEHomePage> {

   late var      container;
   late AppState appState;
   late bool     ceProjectLoading;
   
   var      runningLHSHeight;

   // Frames are screen-specific, fit inside Panes which are app-level.
   static const lhsFrameMinWidth = 250.0;
   static const lhsFrameMaxWidth = 300.0;
   static const rhsFrameMinWidth = 300.0;
   static const buttonWidth     =  80.0;
   static const vBarWidth       =   5.0;
   late double  rhsFrameMaxWidth;
   late double  overlayMaxWidth;

   late bool updateView;
   late bool showApprovals;

   late List<String> ventIds;
   
   List<TextEditingController> controllerPool = [];

   @override
   void initState() {
      super.initState();
      ceProjectLoading = false;
      updateView       = true;
      showApprovals    = false;
      ventIds = [];
   }

   @override
   void dispose() {
      controllerPool.forEach( (c) => c.dispose() );
      super.dispose();
      ventIds = [];
      print( "home dispose" );
   }

   Widget _addHostAcct( HostPlatforms hostPlat ) {
      return makeActionButtonFixed(
         appState,
         "Go",
         buttonWidth,
         () async
         {
            MaterialPageRoute newPage = MaterialPageRoute(builder: (context) => CEAddHostPage(), settings: RouteSettings( arguments: { "hostPlat": hostPlat } ));
            confirmedNav( context, container, newPage );
         });
   }

   Future<String> _chooseProject() async {
      Future<String> _select( List<TextEditingController> cont ) async {
         assert( cont.length == 1 );
         String cep = cont[0].text;
         final cepEntry = appState.ceProject.entries.where( ( entry ) => entry.value.name == cep ).toList();
         assert( cepEntry.length <= 1 );
         if( cepEntry.length < 1 ) {
            showToast( "Project not found.  Please re-enter the name of the Project." );
            return "";
         }
         String cepId = cepEntry[0].key;
         assert( appState.ceProject[ cepId ] != null );
         pop( context, retVal: cepId );
         setState(() => ceProjectLoading = true );         
         await initCEPRepos( context, container, appState.ceProject[ cepId ]! );
         setState(() => ceProjectLoading = false );         
         return "";
      }

      pop( context ); // Add Host popup               
      String item = "Project name";
      String hint = "Type \'Project name\' in the search bar if you need a hint";
      addControllerPool( controllerPool, 0 );
      var retVal = await editList( context, appState, "Select the CE Project", [item], controllerPool.sublist(0, 1), [hint],
                                   () => _select( controllerPool.sublist(0, 1) ), () => pop( context ), null, saveName: "Select" );
      return retVal;
   }

   
   // If user clicks ceProject, we know ceVenture.
   // If user clicks ceVenture, we may know ceProject .. depends on if there are multiple.
   Widget _makeChunk( String itemName, String itemId, String partner, { ceVent = false, initialized = true } ) {
      final textWidth = appState.screenWidth * .4;

      void _setTitle( PointerEvent event )   { setState(() => appState.hoverChunk = ceVent ? "vent " + itemName : itemName ); }
      void _unsetTitle( PointerEvent event ) { setState(() => appState.hoverChunk = "" );       }

      Widget itemTxt = ceVent ?
                       Wrap( spacing: 10, children: [ makeActionableText( appState, itemName, "vent " + itemName, _setTitle, _unsetTitle, textWidth, false, 1 ),
                                                      Container( width: buttonWidth, height: 1 ) ] )
                       : 
                       Wrap( spacing: 10, children: [ makeActionableText( appState, itemName, itemName, _setTitle, _unsetTitle, textWidth, false, 1,
                                                                          sub: true, lgap: 2.0 * appState.GAP_PAD, tgap: appState.TINY_PAD ),
                                                      Container( width: buttonWidth, height: 1 ) ] );

      return GestureDetector(
         onTap: () async
         {
            // Have futureCEProject.  want to pop an option to add to a CEP.  
            if( itemId == "" && partner == "" ) {
               String msg = "Would you like to add this repo (or others) to a CodeEquity Project?  Press continue to do so.";
               await confirm( context, "Add Host Repository to CE Project", msg, _chooseProject, () => pop( context ) );
            }
            else {
               Map<String,int> screenArgs = {"initialPage": 0 };
               if( ceVent ) {
                  appState.selectedCEProject = "";
                  appState.selectedCEVenture = itemId;
                  setState(() => ceProjectLoading = true );
                  
                  if( partner != "" ) {
                     appState.selectedCEProject = partner;
                     await reloadCEProject( context, container );
                  }
                  else {
                     await reloadCEVentureOnly( context, container );
                  }
                  ceProjectLoading = false;

                  // See if there is a 1:1 cep:cev 
                  if( appState.selectedCEProject == "" ) {
                     for( CEProject cep in appState.ceProject.values ) {
                        if( cep.ceVentureId == itemId ) {
                           appState.selectedCEProject == cep.ceProjectId;
                           break;
                        }
                     }
                  }
                  
                  screenArgs["initialPage"] = 3;
               }
               else {
                  
                  appState.selectedCEProject = itemId;
                  assert( partner != "" ); 
                  appState.selectedCEVenture = partner;
                  
                  setState(() => ceProjectLoading = true );
                  await reloadCEProject( context, container );
                  ceProjectLoading = false;
                  screenArgs["initialPage"] = 1;
               }
               
               // uninitialized go to profile to add encourage completion
               if( initialized ) {
                  // initialized CEVs go to equity page, CEPs go to peq summary
                  MaterialPageRoute newPage = MaterialPageRoute(builder: (context) => CEProjectPage(), settings: RouteSettings( arguments: screenArgs ));
                  confirmedNav( context, container, newPage );                  
               }
               else {
                  assert( !ceVent );
                  Map<String,String> screenArgs = {"id": itemId, "profType": "CEProject", "ventId": partner };
                  MaterialPageRoute newPage = MaterialPageRoute(builder: (context) => CEProfilePage(), settings: RouteSettings( arguments: screenArgs ));
                  confirmedNav( context, container, newPage );
               }
            }},
         child: itemTxt
         );
   }


   // XXX Need to add visual cue if repos run out of room, can be hard to tell it's scrollable
   List<Widget> _makeRepos( hosta ) {
      // print( "MakeRepos" );
      final buttonWGaps = buttonWidth + 2*appState.GAP_PAD + appState.TINY_PAD;              // 2*container + button + pad
      final textWidth = min( lhsFrameMaxWidth - buttonWGaps, appState.screenWidth * .15 );   // no bigger than fixed LHS pane width
      List<Widget> repoChunks = [];
      var chunkHeight = 0.0;

      List<Widget> _connectBar = [];
      for( var hostPlat in HostPlatforms.values ) {
         if( hostPlat != HostPlatforms.end ) {
            Widget connect = Row(
               crossAxisAlignment: CrossAxisAlignment.center,
               mainAxisAlignment: MainAxisAlignment.spaceBetween,
               children: <Widget>[ makeTitleText( appState, "Connect to " + enumToStr( hostPlat ), textWidth, false, 1 ),
                                   Container( width: 10 ),
                                   _addHostAcct( hostPlat ),
                                   Container( width: 10 ),
                  ]);
            _connectBar.add( connect );
         }
      }
      
      bool addedMore = false;
      if( hosta == -1 ) {
         for( var i = 0; i < _connectBar.length; i++ ) {
            repoChunks.add( _connectBar[i] );
            chunkHeight += appState.BASE_TXT_HEIGHT + appState.MID_PAD;
            addedMore = true;
         }
      }
      else {
         if( hosta.futureCEProjects.length > 0 ) {
            repoChunks.add( makeTitleText( appState, "Future CodeEquity Projects", textWidth, false, 1 ) );
            chunkHeight += appState.BASE_TXT_HEIGHT + appState.MID_PAD;
            addedMore = true;
         }
         for( var i = 0; i < hosta.futureCEProjects.length; i++ ) {
            repoChunks.add( _makeChunk( hosta.futureCEProjects[i], "", "" ));
            chunkHeight += appState.BASE_TXT_HEIGHT + appState.MID_PAD;
            addedMore = true;
         }
      }
      if( addedMore ) {
         repoChunks.add( Container( height: appState.BASE_TXT_HEIGHT ));
         repoChunks.add( makeHDivider( appState, textWidth, appState.GAP_PAD, appState.screenWidth * .15 ));      
         repoChunks.add( Container( height: appState.BASE_TXT_HEIGHT ));
      }
      chunkHeight += 2*appState.BASE_TXT_HEIGHT + 2;

      runningLHSHeight += chunkHeight;
      return repoChunks;
   }

   
   List<Widget> _makeRefresh( HostPlatforms hplat ) {
      List<Widget> refresh = [];

      final textWidth = min( lhsFrameMaxWidth - (2*appState.FAT_PAD + appState.TINY_PAD), appState.screenWidth * .15 );   // no bigger than fixed LHS pane width
      Widget button = makeActionButtonFixed(
         appState,
         "Refresh Projects",
         textWidth,
         () async
         {
            await updateRepos( context, container, hplat );
            _updateHost();
         }); 
      
      Widget buttonRow = Row(
         crossAxisAlignment: CrossAxisAlignment.center,
         mainAxisAlignment: MainAxisAlignment.spaceBetween,
         children: <Widget>[ Container( width: appState.FAT_PAD),
                             button,
                             Container( width: appState.FAT_PAD),
            ]);
      
      refresh.add( buttonRow );
      refresh.add( Container( height: appState.BASE_TXT_HEIGHT ));

      runningLHSHeight += 2*appState.BASE_TXT_HEIGHT;
      return refresh;
   }
   
   // XXX Need to add visual cue for scroll when relevant - hard to tell.
   List<Widget> _makeCEVs( hosta, segment, { CEVenture? cev = null }) {
      final buttonWGaps = buttonWidth + 2*appState.GAP_PAD + appState.TINY_PAD;      
      final textWidth = min( lhsFrameMaxWidth - buttonWGaps, appState.screenWidth * .15 );   // no bigger than fixed LHS pane width
      List<Widget> chunks = [];
      var chunkHeight = 0.0;

      if( segment == "header" ) {
         Widget _ceVentBar = Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[ makeTitleText( appState, "CodeEquity Ventures", textWidth, false, 1 ),
                                Container( width: 10 ),
                                Container( width: 10 ),
               ]);
         
         chunks.add( _ceVentBar );
         chunkHeight += appState.BASE_TXT_HEIGHT + appState.MID_PAD;
      }
      else if( segment == "body" ) {

         // triggers when ventures are found but CEP is either uncreated, or not yet connected to repos for the current user (check caller)
         if( cev != null ) {
            // XXX doesn't scale well, see profilePage
            CEProject? cep = appState.ceProject.values.firstWhereOrNull( (cep) => cep.ceVentureId == cev.ceVentureId );
            String cepId = cep != null ? cep.ceProjectId : "";

            chunks.add( _makeChunk( cev.name, cev.ceVentureId, cepId, ceVent:true ));
            ventIds.add( cev.ceVentureId );
            chunkHeight += appState.BASE_TXT_HEIGHT + appState.MID_PAD;
            if( cep != null ) { chunks.add( _makeChunk( cep!.name, cepId, cev.ceVentureId, initialized: false )); }
            else              { chunks.add( _makeChunk( "(No name yet)", "-1", cev.ceVentureId, initialized: false )); }         // XXX formalize
            chunkHeight += appState.BASE_TXT_HEIGHT + appState.TINY_PAD;
         }
         else {
            for( final vent in hosta.getVentures( appState) ) {
               List<CEProject> projs = hosta.getCEPsPerVenture( appState, vent.ceVentureId );
               String pid = projs.length == 1 ? projs[0].ceProjectId : "";
               chunks.add( _makeChunk( vent.name, vent.ceVentureId, pid, ceVent:true, ));
               ventIds.add( vent.ceVentureId );
               chunkHeight += appState.BASE_TXT_HEIGHT + appState.MID_PAD;
               for( final cep in projs ) {
                  chunks.add( _makeChunk( cep.name, cep.ceProjectId, vent.ceVentureId ));
                  chunkHeight += appState.BASE_TXT_HEIGHT + appState.TINY_PAD;
               }
            }
         }
      }
      else if( segment == "footer") {
         chunks.add( Container( height: appState.BASE_TXT_HEIGHT ));
         chunks.add( makeHDivider( appState, textWidth, appState.GAP_PAD, appState.screenWidth * .15 ));      
         chunks.add( Container( height: appState.BASE_TXT_HEIGHT ));
         chunkHeight += 2*appState.BASE_TXT_HEIGHT + 2;
      }
         
      runningLHSHeight += chunkHeight;
      return chunks;
   }

   void _updateHost() {
      // print( "UPDATE VIEW SS" );
      setState(() => updateView = true );
   }

   void _updateShowApp( bool val ) {
      setState(() => showApprovals = val );
   }
   
   // Keep LHS panel between 250 and 300px, no matter what.
   Widget _showHostAccts() {
      List<Widget> acctList = [];

      // Whitespace
      acctList.add( Container( height: appState.BASE_TXT_HEIGHT ) );
      runningLHSHeight += appState.BASE_TXT_HEIGHT;
      
      if( appState.myHostAccounts != null || updateView ) {

         if( appState.myHostAccounts.length <= 0 ) {
            acctList.addAll( _makeRepos( -1 ) );
         }
         else {
            ventIds = [];
            acctList.addAll( _makeCEVs( null, "header" ));
            for( final hosta in appState.myHostAccounts ) {
               acctList.addAll( _makeCEVs( hosta, "body" ));
            }
            // Now get ventures that do not yet have an associated CEP
            for( final cev in appState.ceVenture.values ) {
               if( !ventIds.contains( cev.ceVentureId ) && cev.roles.keys.contains( appState.ceUserId )) {
                  acctList.addAll( _makeCEVs( null, "body", cev: cev ));
               }
            }
            acctList.addAll( _makeCEVs( null, "footer" ));            
            for( final hosta in appState.myHostAccounts ) {
               acctList.addAll( _makeRepos( hosta ));
               for( HostPlatforms hplat in HostPlatforms.values ) {
                  if( hplat != HostPlatforms.end ) {
                     acctList.addAll( _makeRefresh( hplat ) );
                  }
               }
            }
            
         }
      }


      updateView = false;
      final lhsMaxWidth  = min( max( appState.screenWidth * .3, lhsFrameMinWidth), lhsFrameMaxWidth );  // i.e. vary between min and max.
      final wrapPoint = lhsMaxWidth + vBarWidth + rhsFrameMinWidth;
      
      // Wrapped?  Reduce height to make room for rhsFrame
      var lhsHeight = appState.screenHeight * .946; // room for top bar
      if( appState.screenWidth < wrapPoint ) {
         lhsHeight = min( lhsHeight, runningLHSHeight );
      }

      return ConstrainedBox(
         constraints: new BoxConstraints(
            minHeight: appState.BASE_TXT_HEIGHT,
            minWidth:  lhsFrameMinWidth,
            maxHeight: lhsHeight,
            maxWidth:  lhsMaxWidth
            ),
         child: ListView(
            scrollDirection: Axis.vertical,
            children: acctList
            ));
   }

   Widget _getActivityPanel() {
      final w1 = rhsFrameMinWidth - appState.GAP_PAD - appState.TINY_PAD;
      if( ceProjectLoading ) {
         return Column( 
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: <Widget>[
               Container( width: w1, height: appState.GAP_PAD ),
               Container( color: appState.BACKGROUND, child: makeTitleText( appState, "Activity", w1, true, 1 )),
               Container( width: w1, height: 1.5 * appState.CELL_HEIGHT ),
               Wrap( spacing: 0, children: [ Container( width: w1, height: 2.0 * appState.CELL_HEIGHT ), CircularProgressIndicator() ] ) 
               ]);
      }
      else if( showApprovals ) {
         return CEApprovalPanel( updateHomeView: _updateHost, updateShowApp: _updateShowApp, rhsFrameMaxWidth: rhsFrameMaxWidth, frameHeightUsed: 10 );
      }
      else {
         return CEActivityPanel( updateHomeView: _updateHost, updateShowApp: _updateShowApp, overlayMaxWidth: overlayMaxWidth, rhsFrameMinWidth: rhsFrameMinWidth, rhsFrameMaxWidth: rhsFrameMaxWidth );
      }
   }
   
   Widget _makeBody( ) {
      if( appState.loaded ) {
         return
            Wrap(
               children: <Widget>[
                  Container(
                     color: Colors.white,
                     child: _showHostAccts()
                     ),
                  const VerticalDivider(
                     color: Colors.grey,
                     thickness: 1,
                     indent: 0,
                     endIndent: 0,
                     width: vBarWidth,
                     ),
                  _getActivityPanel()
                  ]);
      }
      else {
         if( appState.verbose >= 0 ) { print( "AppState (home) reloading" ); }
         return CircularProgressIndicator();
      }
   }

   @override
      Widget build(BuildContext context) {
      assert( AppStateContainer != null );

      container   = AppStateContainer.of(context);
      assert( container != null );
      appState    = container.state;
      
      assert( appState != null );
      
      rhsFrameMaxWidth = appState.MAX_PANE_WIDTH - lhsFrameMaxWidth;
      overlayMaxWidth  = rhsFrameMaxWidth - appState.GAP_PAD - appState.TINY_PAD;

      // ListView horizontal messes with singleChildScroll (to prevent overflow on orientation change). only on this page.
      SystemChrome.setPreferredOrientations([ DeviceOrientation.portraitUp, DeviceOrientation.portraitDown ]);
      appState.screenHeight = MediaQuery.of(context).size.height;
      appState.screenWidth  = MediaQuery.of(context).size.width;
      runningLHSHeight = 0;
      
      if( appState.verbose >= 3 ) { print( "Build Homepage, scaffold x,y: " + appState.screenWidth.toString() + " " + appState.screenHeight.toString() ); }

      return Scaffold(
         appBar: makeTopAppBar( context, "Home" ),
         body: _makeBody( )
         );
   }
}
