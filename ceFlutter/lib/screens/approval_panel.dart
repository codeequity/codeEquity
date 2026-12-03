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

class CEApprovalPanel extends StatefulWidget {
   final updateHomeView;
   final updateShowApp;
   final frameHeightUsed;
   final rhsFrameMaxWidth;

   // Keep size of headers for approvals panel view.  Use this for key indexing
   late int headerTop; 

   CEApprovalPanel(
      {Key? key,
            this.updateHomeView,            
               this.updateShowApp,            
               this.frameHeightUsed,
               this.rhsFrameMaxWidth
            } ) : super(key: key);

  @override
  _CEApprovalState createState() => _CEApprovalState();

}


class _CEApprovalState extends State<CEApprovalPanel> {

   late var      container;
   late AppState appState;

   final listHeaders = ["Issue Title", "Venture", "CE Project", "PEQ" ];

   late double frameMinWidth;
   late double svWidth;
   late double svHeight;
   static const frameMinHeight = 300;
   
   late bool peqsLoaded;
   
   late Widget empty;  // XXX formalize
   late Widget gapPad;
   late Widget fatPad;
   late Widget midPad;
   late Widget hdiv;
   late Widget vSpace; 
   
   @override
   void initState() {
      super.initState();
      peqsLoaded = false;
   }

   @override
   void dispose() {
      super.dispose();
      if( appState.verbose >= 1 ) { print( "approve dispose" ); }
   }

   // XXX
   int getPendingCount() { return 0; }

   List<List<Widget>> _getHeader ( ) {
      final width = ( frameMinWidth - 2*appState.FAT_PAD ) / 2.0;
      final buttonWidth = 100;
      
      List<List<Widget>> header = [];
      String t         = "PEQ issues pending approval";
      Widget spacer    = Container( height: 1, width: ( widget.rhsFrameMaxWidth - t.length - 2*buttonWidth )/2.0 );
      Widget miniSpace = Container( height: 1, width: 9 * appState.GAP_PAD );
      Widget title     = makeIWTitleText( appState, t , false, 1, fontSize: 18 );

      String expl1 = "PEQ issues awaiting approval from across all of your projects (click in for more detail).";

      String tt = "Approve or reject PEQ issues from within your code hosting platform.  If approved, the associated PEQs will have ";
      tt       += "granted status and be permanently awarded to the assignees.";
      
      Widget e1 = makeToolTip( makeIWTitleText( appState, expl1, false, 1 ), tt );

      header.add( [ Container( height: appState.MID_PAD ), empty, empty, empty ] );
      header.add( [ miniSpace, title, empty, empty] );
      header.add( [ e1, empty, empty, empty] );
      
      Widget row0 = Container( width: 1.2*width, child: makeTableText( appState, listHeaders[0], width, appState!.CELL_HEIGHT, false, 1 ) );
      Widget row1 = Container( width: 1.2*width, child: makeTableText( appState, listHeaders[1], width, appState!.CELL_HEIGHT, false, 1 ) );
      Widget row2 = Container( width: 1.2*width, child: makeTableText( appState, listHeaders[2], width, appState!.CELL_HEIGHT, false, 1 ) );
      Widget row3 = Container( width: 0.6*width, child: makeTableText( appState, listHeaders[3], width, appState!.CELL_HEIGHT, false, 1 ) );

      header.add( [ vSpace, vSpace, vSpace, vSpace ] );
      header.add( [ row0, row1, row2, row3 ] );
      header.add( [ hdiv, empty, empty, empty ] );
      
      widget.headerTop = header.length; 
      return header;
   }

   // XXX copy
   void _loadPeqs() async {
      // get all CEPS the currently logged-in user is connected to.  
      if( !appState.gotUserPeqs )
      {
         await updateUserPeqs( container, context, getAll: true );
         setState(() => peqsLoaded = true );
      }
      
   }

   Future<void> _detailPopup( PEQ p ) async {
      final width = ( frameMinWidth - 2*appState.FAT_PAD ) / 2.0;  // XXX 3x
      List<String> userNames = p.ceHolderId.map( (ceuid) {
            assert( appState.cePeople[ceuid] != null );
            return appState.cePeople[ceuid]!.userName;
         }).toList();

      assert( p.hostProjectSub.length >= 2 );
      String hproj = p.hostProjectSub[ p.hostProjectSub.length - 2 ];
      
      Widget details = Column(
         mainAxisSize: MainAxisSize.max,
         mainAxisAlignment: MainAxisAlignment.spaceBetween,
         children: [
            Wrap( spacing: 0, children: [
                     Container( width: width, child: makeTableText( appState, "Title", width, appState!.CELL_HEIGHT, false, 1 )),
                     Container( width: 2*width, child: makeTableText( appState, p.hostIssueTitle, width, appState!.CELL_HEIGHT, false, 1 )),
                     ]), 
            Wrap( spacing: 0, children: [
                     Container( width: width, child: makeTableText( appState, "Assignees", width, appState!.CELL_HEIGHT, false, 1 )),
                     Container( width: 2*width, child: makeToolTip( makeTableText( appState, userNames.toString(), width, appState!.CELL_HEIGHT, false, 1 ), userNames.toString())),
                     ]), 
            Wrap( spacing: 0, children: [
                     Container( width: width, child: makeTableText( appState, "Host project", width, appState!.CELL_HEIGHT, false, 1 )),
                     Container( width: 2*width, child: makeTableText( appState, hproj, width, appState!.CELL_HEIGHT, false, 1 )),
                     ]), 
            Wrap( spacing: 0, children: [
                     Container( width: width, child: makeTableText( appState, "Host repo id", width, appState!.CELL_HEIGHT, false, 1 )),
                     Container( width: 2*width, child: makeTableText( appState, p.hostRepoId, width, appState!.CELL_HEIGHT, false, 1 )),
                     ]), 
            Wrap( spacing: 0, children: [
                     Container( width: width, child: makeTableText( appState, "PEQ Type", width, appState!.CELL_HEIGHT, false, 1 )),
                     Container( width: 2*width, child: makeTableText( appState, enumToStr( p.peqType ), width, appState!.CELL_HEIGHT, false, 1 )),
                     ]), 
            ]);

      List<Widget> buttons = [];
      buttons.add( new TextButton( key: Key( 'Dismiss' ), child: new Text("Dismiss"), onPressed: () => pop( context ) ));
      
      popScroll( context, p.hostIssueTitle + " details", details, buttons );
   }
   
   List<List<Widget>> _getBody() {
      final width = ( frameMinWidth - 2*appState.FAT_PAD ) / 2.0;  // XXX 2x

      List<List<Widget>> body = [];

      // get all CEPS the currently logged-in user is connected to.  
      if( !peqsLoaded )
      {
         Widget spacer  = Container( height: 1, width: (svWidth - 2.0*appState.BASE_TXT_HEIGHT )/2.0 );
         final spinSize = 1.8*appState.BASE_TXT_HEIGHT;         
         Widget spin = Container( width: spinSize, height: spinSize, child: CircularProgressIndicator());
         
         body.add( [ vSpace, empty, empty, empty ]);
         body.add( [ spacer, empty, spin,  empty ] );
         body.add( [ vSpace, empty, empty, empty ]);
      }
      else {
         // filter for selected CEP
         Map<String, PEQ> pend = {};
         for( final upeqs in appState.userPeqs.values ) {
            for( final peq in upeqs ) {
               if( pend[ peq.id ] == null && peq.peqType == PeqType.pending ) {
                  pend[ peq.id ] = peq;
               }
            }
         }

         for( final p in pend.values ) {
            assert( appState.ceProject[ p.ceProjectId ] != null );

            CEProject cep = appState.ceProject[ p.ceProjectId ]!;
            assert( appState.ceVenture[ cep.ceVentureId ] != null );
            CEVenture cev = appState.ceVenture[ cep.ceVentureId ]!;

            void _unsetLink( PointerEvent event ) { setState(() { appState.hoverChunk = ""; });  }
            void _setLink( PointerEvent event )   { setState(() { appState.hoverChunk = p.hostIssueTitle; }); }
               
            Widget title = Container( width: 1.2*width,
                                      child:
                                      GestureDetector(
                                         onTap: () async { await _detailPopup( p ); },
                                         key: Key( p.hostIssueTitle ),
                                         child: makeActionableText( appState, p.hostIssueTitle, p.hostIssueTitle, _setLink, _unsetLink, 1.2*width, false, 1 )
                                         ));
                                      
            Widget peqVal  = Container( width: 0.6*width, child: makeTableText( appState, p.amount.toString(), width, appState!.CELL_HEIGHT, false, 1 ));
            Widget proj    = Container( width: 1.2*width, child: makeTableText( appState, cep.name,  width, appState!.CELL_HEIGHT, false, 1 ));
            Widget vent    = Container( width: 1.2*width, child: makeTableText( appState, cev.name,  width, appState!.CELL_HEIGHT, false, 1 ));
            
            body.add( [title, vent, proj, peqVal ] );
         }
      }
      return body;
   }
   
   Widget getPending( context ) {
      final buttonWidth = 100;  // XXX copy
      
      _loadPeqs();
      
      List<List<Widget>> pending = [];

      pending.addAll( _getHeader( ) );
      
      pending.addAll( _getBody( ) );
      
      pending.add( [ vSpace, vSpace, vSpace, vSpace ] );
      pending.add( [ makeActionButtonFixed( appState, "Toggle view", buttonWidth,
                                            ()
                                            {
                                               widget.updateShowApp( false );
                                               widget.updateHomeView();
                                            }),
                     empty, empty, empty, empty
                      ]);

      return ScrollConfiguration(
         behavior: MyCustomScrollBehavior(),
         child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
               height: svHeight,
               width: widget.rhsFrameMaxWidth,
               child: ListView(
                  children: List.generate(
                     pending.length,
                     (indexX) => Row(
                        key: Key( 'pending ' + ( indexX - widget.headerTop ).toString() ),                           
                        children: List.generate( 
                           pending[0].length,
                           (indexY) => pending[indexX][indexY] ))
                     )))));

   }
   
   @override
   Widget build(BuildContext context) {

      container = AppStateContainer.of(context);
      appState  = container.state;
      assert( appState != null );

      frameMinWidth  = appState.MIN_PANE_WIDTH;
      svHeight       = ( appState.screenHeight - widget.frameHeightUsed ) * .9;
      svWidth        = appState.MAX_PANE_WIDTH; 

      empty     = Container( width: 1, height: 1 );
      gapPad    = Container( width: appState.GAP_PAD*2.0, height: 1 );
      fatPad    = Container( width: appState.FAT_PAD, height: 1 );
      midPad    = Container( width: appState.MID_PAD, height: 1 );
      vSpace    = Container( width: 1, height: appState!.CELL_HEIGHT * .5 );

      Widget hd = makeHDivider( appState, widget.rhsFrameMaxWidth - 2*appState.GAP_PAD, appState.TINY_PAD, appState.TINY_PAD, tgap: appState.TINY_PAD, bgap: appState.TINY_PAD );
      hdiv      = Wrap( spacing: 0, children: [fatPad, hd] );   

      if( appState.gotUserPeqs )  { peqsLoaded = true; }
      if( appState.verbose >= 4 ) { print( "APPROVAL BUILD. " + peqsLoaded.toString() ); }
      
      return getPending( context );
   }
}
