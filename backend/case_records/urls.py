from rest_framework.routers import DefaultRouter

from .views import CaseExpenseViewSet, CaseNoteViewSet

router = DefaultRouter()
router.register('case-expenses', CaseExpenseViewSet, basename='case-expense')
router.register('case-notes', CaseNoteViewSet, basename='case-note')

urlpatterns = router.urls