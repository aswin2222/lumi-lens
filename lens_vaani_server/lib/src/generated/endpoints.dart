/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:typed_data' as _idt;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;
import '../auth/guest_endpoint.dart' as _ibkbr31c;
import '../auth/jwt_refresh_endpoint.dart' as _inwq3ztq;
import '../endpoints/dialect_endpoint.dart' as _ig6dwxm0;
import '../endpoints/room_endpoint.dart' as _io7erjyw;

class Endpoints extends _is.EndpointDispatch {
  @override
  void initializeEndpoints(_is.Server server) {
    initializeOwnEndpoints(server);
    modules['serverpod_auth_idp'] = _iais.Endpoints()
      ..initializeOwnEndpoints(server);
    modules['serverpod_auth_core'] = _iacs.Endpoints()
      ..initializeOwnEndpoints(server);
  }

  @override
  void initializeOwnEndpoints(_is.Server server) {
    var endpoints = <String, _is.Endpoint>{
      'guest': _ibkbr31c.GuestEndpoint()
        ..initialize(
          server,
          'guest',
          null,
        ),
      'jwtRefresh': _inwq3ztq.JwtRefreshEndpoint()
        ..initialize(
          server,
          'jwtRefresh',
          null,
        ),
      'dialect': _ig6dwxm0.DialectEndpoint()
        ..initialize(
          server,
          'dialect',
          null,
        ),
      'room': _io7erjyw.RoomEndpoint()
        ..initialize(
          server,
          'room',
          null,
        ),
    };
    connectors['guest'] = _is.EndpointConnector(
      name: 'guest',
      endpoint: endpoints['guest']!,
      methodConnectors: {
        'login': _is.MethodConnector(
          name: 'login',
          params: {
            'token': _is.ParameterDescription(
              name: 'token',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['guest'] as _ibkbr31c.GuestEndpoint).login(
                session,
                token: params['token'],
              ),
        ),
      },
    );
    connectors['jwtRefresh'] = _is.EndpointConnector(
      name: 'jwtRefresh',
      endpoint: endpoints['jwtRefresh']!,
      methodConnectors: {
        'refreshAccessToken': _is.MethodConnector(
          name: 'refreshAccessToken',
          params: {
            'refreshToken': _is.ParameterDescription(
              name: 'refreshToken',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['jwtRefresh'] as _inwq3ztq.JwtRefreshEndpoint)
                      .refreshAccessToken(
                        session,
                        refreshToken: params['refreshToken'],
                      ),
        ),
      },
    );
    connectors['dialect'] = _is.EndpointConnector(
      name: 'dialect',
      endpoint: endpoints['dialect']!,
      methodConnectors: {
        'list': _is.MethodConnector(
          name: 'list',
          params: {
            'label': _is.ParameterDescription(
              name: 'label',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'lang': _is.ParameterDescription(
              name: 'lang',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['dialect'] as _ig6dwxm0.DialectEndpoint).list(
                    session,
                    params['label'],
                    params['lang'],
                  ),
        ),
        'add': _is.MethodConnector(
          name: 'add',
          params: {
            'label': _is.ParameterDescription(
              name: 'label',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'lang': _is.ParameterDescription(
              name: 'lang',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'word': _is.ParameterDescription(
              name: 'word',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'district': _is.ParameterDescription(
              name: 'district',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['dialect'] as _ig6dwxm0.DialectEndpoint).add(
                    session,
                    params['label'],
                    params['lang'],
                    params['word'],
                    params['district'],
                  ),
        ),
        'vote': _is.MethodConnector(
          name: 'vote',
          params: {
            'wordId': _is.ParameterDescription(
              name: 'wordId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['dialect'] as _ig6dwxm0.DialectEndpoint).vote(
                    session,
                    params['wordId'],
                  ),
        ),
      },
    );
    connectors['room'] = _is.EndpointConnector(
      name: 'room',
      endpoint: endpoints['room']!,
      methodConnectors: {
        'setNickname': _is.MethodConnector(
          name: 'setNickname',
          params: {
            'nickname': _is.ParameterDescription(
              name: 'nickname',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).setNickname(
                    session,
                    params['nickname'],
                  ),
        ),
        'saveWorkout': _is.MethodConnector(
          name: 'saveWorkout',
          params: {
            'room': _is.ParameterDescription(
              name: 'room',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'clientId': _is.ParameterDescription(
              name: 'clientId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'exercise': _is.ParameterDescription(
              name: 'exercise',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'reps': _is.ParameterDescription(
              name: 'reps',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'score': _is.ParameterDescription(
              name: 'score',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).saveWorkout(
                    session,
                    params['room'],
                    params['clientId'],
                    params['exercise'],
                    params['reps'],
                    params['score'],
                  ),
        ),
        'shareFind': _is.MethodConnector(
          name: 'shareFind',
          params: {
            'room': _is.ParameterDescription(
              name: 'room',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'clientId': _is.ParameterDescription(
              name: 'clientId',
              type: _is.getType<_is.UuidValue>(),
              nullable: false,
            ),
            'label': _is.ParameterDescription(
              name: 'label',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'word': _is.ParameterDescription(
              name: 'word',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'lang': _is.ParameterDescription(
              name: 'lang',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'photo': _is.ParameterDescription(
              name: 'photo',
              type: _is.getType<_idt.ByteData>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).shareFind(
                    session,
                    params['room'],
                    params['clientId'],
                    params['label'],
                    params['word'],
                    params['lang'],
                    params['photo'],
                  ),
        ),
        'photo': _is.MethodConnector(
          name: 'photo',
          params: {
            'room': _is.ParameterDescription(
              name: 'room',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'id': _is.ParameterDescription(
              name: 'id',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['room'] as _io7erjyw.RoomEndpoint).photo(
                session,
                params['room'],
                params['id'],
              ),
        ),
        'removeFind': _is.MethodConnector(
          name: 'removeFind',
          params: {
            'id': _is.ParameterDescription(
              name: 'id',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['room'] as _io7erjyw.RoomEndpoint).removeFind(
                    session,
                    params['id'],
                  ),
        ),
        'watch': _is.MethodStreamConnector(
          name: 'watch',
          params: {
            'room': _is.ParameterDescription(
              name: 'room',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          streamParams: {},
          returnType: _is.MethodStreamReturnType.streamType,
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
                Map<String, Stream> streamParams,
              ) => (endpoints['room'] as _io7erjyw.RoomEndpoint).watch(
                session,
                params['room'],
              ),
        ),
      },
    );
  }
}
