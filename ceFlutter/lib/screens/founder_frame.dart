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
   late Widget miniSpace;
   late Widget vSpace;
   late Widget fatPad;
   late Widget hdiv;
   
   final listHeaders = ["User name", "Project", "PEQ", "Grantor", "Grant Date" ];
   final headerTips  = ["", "", "Total current founder PEQ count for this project", "", "" ];
   
   late bool      peqsLoaded;
   
   @override
   void initState() {
      headerTop = 0;
      super.initState();
      peqsLoaded = false;
   }

   @override
   void dispose() {
      super.dispose();
   }

   void _loadPeqs( List<String> ceps ) async {
      if( !peqsLoaded ) {
         await Future.wait([
                              for( String cepId in ceps ) updateCEPeqs( container, context, cepId: cepId, force: true )
                              ]);
         setState(() => peqsLoaded = true );
      }
   }

   // XXX copy.  could move this to widget utils
   List<Widget> _makeRow( List<String> args, {toolTips = const []} ) {
      final width = ( frameMinWidth - 2*appState.FAT_PAD ) / 2.0;
      assert( listHeaders.length == 5 );
      assert( args.length == listHeaders.length );
      
      List<Widget> children = [];
      for( int i = 0; i < args.length; i++ ) {
         Widget child = makeTableText( appState, args[i], width, appState!.CELL_HEIGHT, false, 1 );
         assert( toolTips.length == args.length || toolTips.length == 0 );
         if( toolTips.length != 0 && toolTips[i] != "" ) {
            child = makeToolTip( child, toolTips[i] );
         }
         children.add( child );
      }
      
      Widget row0 = Container( width: 1.0*width, child: children[0] );  // uname
      Widget row1 = Container( width: 0.8*width, child: children[1] );  // proj
      Widget row2 = Container( width: .9*width,  child: children[2] );  // peq
      Widget row3 = Container( width: .9*width,  child: children[3] );  // grantor
      Widget row4 = Container( width: .9*width,  child: children[4] );  // date
      return [ row0, row1, row2, row3, row4 ];
   }

   List<List<Widget>> _getHeader( CEVenture cev ) {
      final buttonWidth = 100;

      final svHeight = ( appState.screenHeight - widget.frameHeightUsed ) * .9;
      final svWidth  = appState.MAX_PANE_WIDTH; 

      List<List<Widget>> header = [];
      
      // XXX nicer?  avg width fontsize 18 ?
      Widget spacer = Container( height: 1, width: (svWidth - cev!.name.length * 14.0)/2.0 );
      
      // Title
      header.addAll( [[ Container( height: appState.MID_PAD ), empty, empty, empty, empty ]] );
      header.addAll( [[ spacer, makeIWTitleText( appState, cev!.name, false, 1, fontSize: 18), empty, empty, empty ]] );

      String expl1 = "Founder grants for this venture.  A possibly viable idea has value even before implementation begins.";
      String expl2 = "Founder contributions are recognized here.  These PEQs are not associated with software contributions,";
      String expl3 = "however the class of the option is identical to PEQs granted through software contributions.";
      
      header.addAll( [[ miniSpace, makeIWTitleText( appState, expl1, false, 1 ), empty, empty, empty ]] );
      header.addAll( [[ miniSpace, makeIWTitleText( appState, expl2, false, 1 ), empty, empty, empty ]] );
      header.addAll( [[ miniSpace, makeIWTitleText( appState, expl3, false, 1 ), empty, empty, empty ]] );

      header.add( [ vSpace, vSpace, vSpace, vSpace, vSpace, vSpace, vSpace ] );
      header.add( _makeRow( listHeaders, toolTips: headerTips ) );
      header.add( [ hdiv, empty, empty, empty, empty, empty, empty ] );
      
      headerTop = header.length;
      return header;
   }


   List<List<Widget>> _getFG( CEVenture cev, List<String> ceps ) {
      final width = ( frameMinWidth - 2*appState.FAT_PAD ) / 2.0;
      final buttonWidth = 100;
      List<List<Widget>> fgs = [];

      if( !peqsLoaded )
      {
         Widget spacer  = Container( height: 1, width: (svWidth - 2.0*appState.BASE_TXT_HEIGHT )/2.0 );
         final spinSize = 1.8*appState.BASE_TXT_HEIGHT;         
         Widget spin = Container( width: spinSize, height: spinSize, child: CircularProgressIndicator());
         
         fgs.add( [ vSpace, empty, empty, empty, empty, empty, empty ]);
         fgs.add( [ spacer, empty, empty, empty, spin, empty, empty ] );
         fgs.add( [ vSpace, empty, empty, empty, empty, empty, empty ]);
      }
      else {
      
         // Founders list is drawn both from founder role (may or may not have a grant), and people with peqs.type==fg (may or may not have active role)         
         List<String> founder = cev.founders;

         for( String cepId in ceps ) {
            print( "expensive" );
            assert( appState.cePeqs[ cepId ] != null );
            
            for( PEQ p in appState.cePeqs[ cepId ]! ) {
               if( p.contrType == ContrType.founder ) {
                  assert( p.ceHolderId.length == 1 );
                  if( !founder.contains( p.ceHolderId[0] )) { founder.add( p.ceHolderId[0] ); }
               }
            }
         }

         for( String f in founder ) {
            fgs.add( [ makeTableText( appState, f, width, appState!.CELL_HEIGHT, false, 1 ), empty, empty, empty, empty ] );
         }
      }
      
      return fgs;
   }   

   Widget _getBody() {

      if( appState.screenHeight < frameMinHeight ) {
         return makeTitleText( appState, "Really?  Can't we be a little taller?", frameMinHeight, false, 1, fontSize: 18);
      }
      
      CEVenture? cev = appState.ceVenture[ appState.selectedCEVenture ];
      if( cev == null ) { return makeTitleText( appState, "First choose Project or Venture from home screen.", 8*appState.CELL_HEIGHT, false, 1, fontSize: 16); }

      List<String> ceps = [];
      for( CEProject cep in appState.ceProject.values ) {
         if( cep.ceVentureId == cev!.ceVentureId ) { ceps.add( cep.ceProjectId ); }
      }
      _loadPeqs( ceps );
      
      List<List<Widget>> grants = [];

      grants.addAll( _getHeader( cev! ));
      grants.addAll( _getFG( cev!, ceps ));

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
   
   @override
   Widget build(BuildContext context) {

      container = widget.appContainer;   
      appState  = container.state;
      assert( appState != null );

      frameMinWidth  = appState.MIN_PANE_WIDTH;
      svHeight       = ( appState.screenHeight - widget.frameHeightUsed ) * .9;
      svWidth        = appState.MAX_PANE_WIDTH; 
      miniSpace      = Container( height: 1, width: 6 * appState.GAP_PAD );
      vSpace         = Container( width: 1, height: appState!.CELL_HEIGHT * .5 );
      empty          = Container( width: 1, height: 1 );

      fatPad    = Container( width: appState.FAT_PAD, height: 1 );
      Widget hd = makeHDivider( appState, svWidth - 2*appState.GAP_PAD, appState.TINY_PAD, appState.TINY_PAD, tgap: appState.TINY_PAD, bgap: appState.TINY_PAD );
      hdiv      = Wrap( spacing: 0, children: [fatPad, hd] );   
      
      if( appState.verbose >= 1 ) { print( "Founder Grants BUILD. " ); }
      
      return _getBody();
   }
}
