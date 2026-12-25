
from django.db import transaction
from django.utils import timezone

from rest_framework import viewsets, permissions
from rest_framework.exceptions import PermissionDenied

from .models import Hearing
from .serializers import HearingSerializer


def sync_case_next_hearing(case):
    """
    Keep the Case next-hearing fields synchronized
    with its earliest upcoming scheduled hearing.
    """
    next_hearing = Hearing.objects.filter(
        case=case,
        status='scheduled',
        hearing_date__gte=timezone.localdate()
    ).order_by(
        'hearing_date',
        'hearing_time',
        'id'
    ).first()

    if next_hearing:
        case.next_hearing_date = next_hearing.hearing_date
        case.next_hearing_time = next_hearing.hearing_time
    else:
        case.next_hearing_date = None
        case.next_hearing_time = None

    case.save()


class HearingViewSet(viewsets.ModelViewSet):

    serializer_class = HearingSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return Hearing.objects.filter(
            case__lawyer=self.request.user
        )

    @transaction.atomic
    def perform_create(self, serializer):
        case = serializer.validated_data['case']

        if case.lawyer != self.request.user:
            raise PermissionDenied(
                "You cannot schedule a hearing for another lawyer's case."
            )

        serializer.save()
        sync_case_next_hearing(case)

    @transaction.atomic
    def perform_update(self, serializer):
        old_case = serializer.instance.case

        new_case = serializer.validated_data.get(
            'case',
            old_case
        )

        if new_case.lawyer != self.request.user:
            raise PermissionDenied(
                "You cannot move a hearing to another lawyer's case."
            )

        hearing = serializer.save()

        sync_case_next_hearing(old_case)

        if new_case != old_case:
            sync_case_next_hearing(new_case)

    @transaction.atomic
    def perform_destroy(self, instance):
        case = instance.case
        instance.delete()
        sync_case_next_hearing(case)
