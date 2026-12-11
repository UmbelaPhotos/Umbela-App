//
//  Generated code. Do not modify.
//  source: v1/photo.proto
//

import "package:connectrpc/connect.dart" as connect;

import "photo.pb.dart" as v1photo;

abstract final class PhotoService {
  /// Fully-qualified name of the PhotoService service.
  static const name = 'umbela.v1.PhotoService';

  static const getTimeline = connect.Spec(
    '/$name/GetTimeline',
    connect.StreamType.unary,
    v1photo.GetTimelineRequest.new,
    v1photo.GetTimelineResponse.new,
  );

  /// Photo count per month, newest first. Tiny; lets the client lay out the
  /// whole timeline and jump anywhere before loading a single photo.
  static const getTimelineBuckets = connect.Spec(
    '/$name/GetTimelineBuckets',
    connect.StreamType.unary,
    v1photo.GetTimelineBucketsRequest.new,
    v1photo.GetTimelineBucketsResponse.new,
  );

  static const streamThumbnail = connect.Spec(
    '/$name/StreamThumbnail',
    connect.StreamType.server,
    v1photo.GetThumbnailRequest.new,
    v1photo.Chunk.new,
  );

  static const streamIntermediateImage = connect.Spec(
    '/$name/StreamIntermediateImage',
    connect.StreamType.server,
    v1photo.GetIntermediateImageRequest.new,
    v1photo.Chunk.new,
  );

  static const streamFullImage = connect.Spec(
    '/$name/StreamFullImage',
    connect.StreamType.server,
    v1photo.GetFullImageRequest.new,
    v1photo.Chunk.new,
  );

  static const getPhotoDetails = connect.Spec(
    '/$name/GetPhotoDetails',
    connect.StreamType.unary,
    v1photo.GetPhotoDetailsRequest.new,
    v1photo.GetPhotoDetailsResponse.new,
  );

  /// Acciones sobre fotos (Pantalla 7 - Visor)
  static const toggleFavorite = connect.Spec(
    '/$name/ToggleFavorite',
    connect.StreamType.unary,
    v1photo.ToggleFavoriteRequest.new,
    v1photo.ToggleFavoriteResponse.new,
  );

  /// Sends the photo to the trash; nothing is erased.
  static const deletePhoto = connect.Spec(
    '/$name/DeletePhoto',
    connect.StreamType.unary,
    v1photo.DeletePhotoRequest.new,
    v1photo.DeletePhotoResponse.new,
  );

  static const listTrash = connect.Spec(
    '/$name/ListTrash',
    connect.StreamType.unary,
    v1photo.ListTrashRequest.new,
    v1photo.ListTrashResponse.new,
  );

  static const restorePhoto = connect.Spec(
    '/$name/RestorePhoto',
    connect.StreamType.unary,
    v1photo.RestorePhotoRequest.new,
    v1photo.RestorePhotoResponse.new,
  );

  /// Erases a photo that is in the trash for good.
  static const deletePhotoPermanently = connect.Spec(
    '/$name/DeletePhotoPermanently',
    connect.StreamType.unary,
    v1photo.DeletePhotoPermanentlyRequest.new,
    v1photo.DeletePhotoPermanentlyResponse.new,
  );

  static const emptyTrash = connect.Spec(
    '/$name/EmptyTrash',
    connect.StreamType.unary,
    v1photo.EmptyTrashRequest.new,
    v1photo.EmptyTrashResponse.new,
  );

  static const addPhotoToAlbum = connect.Spec(
    '/$name/AddPhotoToAlbum',
    connect.StreamType.unary,
    v1photo.AddPhotoToAlbumRequest.new,
    v1photo.AddPhotoToAlbumResponse.new,
  );

  static const listPeople = connect.Spec(
    '/$name/ListPeople',
    connect.StreamType.unary,
    v1photo.ListPeopleRequest.new,
    v1photo.ListPeopleResponse.new,
  );

  static const labelPerson = connect.Spec(
    '/$name/LabelPerson',
    connect.StreamType.unary,
    v1photo.LabelPersonRequest.new,
    v1photo.LabelPersonResponse.new,
  );

  static const getPersonDetails = connect.Spec(
    '/$name/GetPersonDetails',
    connect.StreamType.unary,
    v1photo.GetPersonDetailsRequest.new,
    v1photo.GetPersonDetailsResponse.new,
  );

  static const setPersonCover = connect.Spec(
    '/$name/SetPersonCover',
    connect.StreamType.unary,
    v1photo.SetPersonCoverRequest.new,
    v1photo.SetPersonCoverResponse.new,
  );

  static const listAlbums = connect.Spec(
    '/$name/ListAlbums',
    connect.StreamType.unary,
    v1photo.ListAlbumsRequest.new,
    v1photo.ListAlbumsResponse.new,
  );

  static const createAlbum = connect.Spec(
    '/$name/CreateAlbum',
    connect.StreamType.unary,
    v1photo.CreateAlbumRequest.new,
    v1photo.CreateAlbumResponse.new,
  );

  static const setAlbumCover = connect.Spec(
    '/$name/SetAlbumCover',
    connect.StreamType.unary,
    v1photo.SetAlbumCoverRequest.new,
    v1photo.SetAlbumCoverResponse.new,
  );

  static const listPlaces = connect.Spec(
    '/$name/ListPlaces',
    connect.StreamType.unary,
    v1photo.ListPlacesRequest.new,
    v1photo.ListPlacesResponse.new,
  );

  static const searchPhotos = connect.Spec(
    '/$name/SearchPhotos',
    connect.StreamType.unary,
    v1photo.SearchPhotosRequest.new,
    v1photo.SearchPhotosResponse.new,
  );

  /// The models added by the user, and which ones are in use.
  static const listAIModels = connect.Spec(
    '/$name/ListAIModels',
    connect.StreamType.unary,
    v1photo.ListAIModelsRequest.new,
    v1photo.ListAIModelsResponse.new,
  );

  static const setAIModel = connect.Spec(
    '/$name/SetAIModel',
    connect.StreamType.unary,
    v1photo.SetAIModelRequest.new,
    v1photo.SetAIModelResponse.new,
  );

  /// Phone backup: ask which hashes the vault lacks, then upload those.
  static const filterNewPhotos = connect.Spec(
    '/$name/FilterNewPhotos',
    connect.StreamType.unary,
    v1photo.FilterNewPhotosRequest.new,
    v1photo.FilterNewPhotosResponse.new,
  );

  static const uploadPhoto = connect.Spec(
    '/$name/UploadPhoto',
    connect.StreamType.unary,
    v1photo.UploadPhotoRequest.new,
    v1photo.UploadPhotoResponse.new,
  );
}
