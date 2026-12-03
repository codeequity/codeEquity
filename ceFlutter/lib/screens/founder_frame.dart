import 'dart:math';     // min/max
import 'dart:ui';       // pointerKinds
import 'dart:convert';  // json encode/decode

import 'package:flutter/material.dart';

import 'package:ceFlutter/app_state_container.dart';

import 'package:ceFlutter/utils/widgetUtils.dart';
import 'package:ceFlutter/utils/ceUtils.dart';

import 'package:ceFlutter/models/app_state.dart';
import 'package:ceFlutter/models/CEVenture.dart';
import 'package:ceFlutter/models/CEProject.dart';
import 'package:ceFlutter/models/PEQ.dart';
import 'package:ceFlutter/models/Person.dart';

class CEFounderFrame extends StatefulWidget {
   final frameHeightUsed;
   var   appContainer;

   CEFounderFrame(
      {Key? key,
            this.appContainer,
            this.frameHeightUsed
            } ) : super(key: key);

  @override
  _CEFounderState createState() => _CEFounderState();

}


class _CEFounderState extends State<CEFounderFrame> {

   late var      container;
   late AppState appState;

   late double frameMinWidth;
   late double svWidth;
   late double svHeight;
   static const frameMinHeight = 300;

   late int headerTop;
   late Widget empty;
   
   @override
   void initState() {
      headerTop = 0;
      super.initState();
   }

   @override
   void dispose() {
      super.dispose();
   }

   Widget getFounderGrants() {
      final buttonWidth = 100;

      final svHeight = ( appState.screenHeight - widget.frameHeightUsed ) * .9;
      final svWidth  = appState.MAX_PANE_WIDTH; 
      
      CEVenture? cev = appState.ceVenture[ appState.selectedCEVenture ];

      // Was anything set yet?
      if( cev == null ) { return makeTitleText( appState, "First choose Venture from home screen.", 8*appState.CELL_HEIGHT, false, 1, fontSize: 16); }

      // XXX nicer?  avg width fontsize 18 ?
      Widget spacer = Container( height: 1, width: (svWidth - cev!.name.length * 14.0)/2.0 );
      List<List<Widget>> grants = [];
      
      // Title
      grants.addAll( [[ Container( height: appState.MID_PAD ), empty, empty, empty, empty ]] );
      grants.addAll( [[ spacer, makeIWTitleText( appState, cev!.name, false, 1, fontSize: 18), empty, empty, empty ]] );

      String expl1 = "Member statistics for this Venture.  Every collaborator below has signed privacy and equity agreements.";
      String expl2 = "Current versions available here: ";
      
      grants.addAll( [[ makeIWTitleText( appState, expl1, false, 1 ), empty, empty, empty, empty ]] );
      grants.addAll( [[ makeIWTitleText( appState, expl2, false, 1 ), empty, empty, empty, empty ]] );

      headerTop = grants.length;
      
      if( appState.screenHeight < frameMinHeight ) {
         return makeTitleText( appState, "Really?  Can't we be a little taller?", frameMinHeight, false, 1, fontSize: 18);
      }
      else {
         var categoryCount = min( grants.length, appState.MAX_SCROLL_DEPTH );
         var categoryWidth = grants.length == 0 ? appState.MAX_SCROLL_DEPTH : grants[0].length; 
         var itemCount     = max( categoryCount, grants.length );

         return ScrollConfiguration(
            behavior: MyCustomScrollBehavior(),
            child: SingleChildScrollView(
               scrollDirection: Axis.horizontal,
               child: SizedBox(
                  height: svHeight,
                  width: svWidth,
                  child: ListView(
                     children: List.generate(
                        grants.length,
                        (indexX) => Row(
                           key: Key( 'founderGrant ' + ( indexX - headerTop ).toString() ),                           
                           children: List.generate( 
                              grants[0].length,
                              (indexY) => grants[indexX][indexY] ))
                        )))));
      }
   }
   
   @override
   Widget build(BuildContext context) {

      container = widget.appContainer;   
      appState  = container.state;
      assert( appState != null );

      frameMinWidth  = appState.MIN_PANE_WIDTH;
      svHeight       = ( appState.screenHeight - widget.frameHeightUsed ) * .9;
      svWidth        = appState.MAX_PANE_WIDTH; 

      empty = Container( width: 1, height: 1 );
      
      if( appState.verbose >= 1 ) { print( "Founder Grants BUILD. " ); }
      
      return getFounderGrants();
   }
}
